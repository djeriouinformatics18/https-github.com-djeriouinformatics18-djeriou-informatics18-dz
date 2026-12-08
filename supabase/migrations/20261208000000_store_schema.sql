-- Supabase schema for Djeriou Informatics 18 DZ
create extension if not exists pgcrypto;

create table if not exists public.categories (
  id bigint generated always as identity primary key,
  name text not null unique,
  icon text default '💻',
  created_at timestamptz not null default now()
);

create table if not exists public.products (
  id bigint generated always as identity primary key,
  category_id bigint references public.categories(id) on delete set null,
  name text not null,
  brand text default '',
  model text default '',
  specs text default '',
  description text default '',
  price numeric(12,2) not null default 0,
  stock integer not null default 0 check (stock >= 0),
  status text not null default 'متاح',
  image_path text,
  image_url text,
  image_ratio text default '4 / 3',
  image_fit text default 'cover',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.orders (
  id bigint generated always as identity primary key,
  order_number text not null unique,
  customer_name text not null,
  phone text not null,
  wilaya text,
  commune text,
  address text,
  carrier text,
  payment text,
  subtotal numeric(12,2) not null default 0,
  status text not null default 'جديد',
  courier_tracking text,
  confirmed_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.order_items (
  id bigint generated always as identity primary key,
  order_id bigint not null references public.orders(id) on delete cascade,
  product_id bigint references public.products(id) on delete set null,
  name text not null,
  model text default '',
  quantity integer not null default 1 check (quantity > 0),
  unit_price numeric(12,2) not null default 0
);

create table if not exists public.store_settings (
  id integer primary key default 1,
  name text,
  email text,
  phone text,
  facebook text,
  tiktok text,
  updated_at timestamptz not null default now(),
  constraint single_store_settings check (id = 1)
);

create table if not exists public.store_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

alter table public.categories enable row level security;
alter table public.products enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.store_settings enable row level security;

create or replace function public.is_store_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.store_admins where user_id = auth.uid())
$$;

create policy "public read categories" on public.categories for select using (true);
create policy "public read products" on public.products for select using (status <> 'غير نشط');
create policy "public read settings" on public.store_settings for select using (true);
create policy "admin all categories" on public.categories for all using (public.is_store_admin()) with check (public.is_store_admin());
create policy "admin all products" on public.products for all using (public.is_store_admin()) with check (public.is_store_admin());
create policy "admin all settings" on public.store_settings for all using (public.is_store_admin()) with check (public.is_store_admin());
create policy "admin read orders" on public.orders for select using (public.is_store_admin());
create policy "admin manage orders" on public.orders for update using (public.is_store_admin()) with check (public.is_store_admin());
create policy "admin read/delete order items" on public.order_items for all using (public.is_store_admin()) with check (public.is_store_admin());

insert into public.store_settings(id,name,email,phone,facebook,tiktok)
values (1,'Djeriou Informatics 18 DZ','djeriou.informatics18@gmail.com','0778484866','djeriou informatics18 dz','djeriou informatics18 dz')
on conflict (id) do nothing;

insert into storage.buckets(id,name,public) values ('product-images','product-images',true)
on conflict (id) do update set public = true;

create policy "public read product images" on storage.objects for select using (bucket_id='product-images');
create policy "admins upload product images" on storage.objects for insert with check (bucket_id='product-images' and public.is_store_admin());
create policy "admins update product images" on storage.objects for update using (bucket_id='product-images' and public.is_store_admin()) with check (bucket_id='product-images' and public.is_store_admin());
create policy "admins delete product images" on storage.objects for delete using (bucket_id='product-images' and public.is_store_admin());

create or replace function public.create_store_order(
  p_customer_name text,
  p_phone text,
  p_wilaya text,
  p_commune text,
  p_address text,
  p_carrier text,
  p_payment text,
  p_items jsonb
) returns bigint language plpgsql security definer set search_path = public as $$
declare
  v_order_id bigint;
  v_number text;
  v_item jsonb;
  v_product products%rowtype;
  v_qty integer;
  v_subtotal numeric(12,2) := 0;
begin
  if coalesce(trim(p_customer_name),'')='' or coalesce(trim(p_phone),'')='' then
    raise exception 'customer name and phone are required';
  end if;
  if p_items is null or jsonb_array_length(p_items)=0 then
    raise exception 'cart is empty';
  end;

  v_number := 'DI-' || extract(epoch from clock_timestamp())::bigint;
  insert into public.orders(order_number,customer_name,phone,wilaya,commune,address,carrier,payment)
  values(v_number,p_customer_name,p_phone,p_wilaya,p_commune,p_address,p_carrier,p_payment)
  returning id into v_order_id;

  for v_item in select * from jsonb_array_elements(p_items)
  loop
    v_qty := greatest(1, least(99, coalesce((v_item->>'quantity')::integer,1)));
    select * into v_product from public.products where id=(v_item->>'product_id')::bigint for update;
    if not found or v_product.status='غير نشط' or v_product.status='نفذ المخزون' or v_product.stock < v_qty then
      raise exception 'product unavailable';
    end if;
    update public.products set stock=stock-v_qty, updated_at=now() where id=v_product.id;
    insert into public.order_items(order_id,product_id,name,model,quantity,unit_price)
    values(v_order_id,v_product.id,v_product.name,v_product.model,v_qty,v_product.price);
    v_subtotal := v_subtotal + v_product.price*v_qty;
  end loop;

  update public.orders set subtotal=v_subtotal where id=v_order_id;
  return v_order_id;
end;
$$;

revoke all on function public.create_store_order(text,text,text,text,text,text,text,jsonb) from public;
grant execute on function public.create_store_order(text,text,text,text,text,text,text,jsonb) to anon, authenticated;
