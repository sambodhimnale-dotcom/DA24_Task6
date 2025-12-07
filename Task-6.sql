create table accounts (
    account_id serial primary key,
    client_name varchar(100) not null,
    account_type varchar(50) not null,
    current_balance numeric(15, 2) not null,
    open_date date not null,
    branch_code varchar(10) not null,
    account_status varchar(20) default 'Open',
    min_balance numeric(15, 2) default 0.00,
    check (account_type in ('Savings', 'Checking', 'Fixed Deposit')) 
);

select * from accounts;

create or replace function update_account_info(
    p_account_id int,
    p_new_min_balance numeric,
    p_new_status varchar
)
returns text
language plpgsql
as $$
begin
    if not exists (select 1 from accounts where account_id = p_account_id) then
        return 'account id not found';
    end if;
	
    if p_new_status not in ('open', 'closed', 'suspended') then
        return 'invalid status';
    end if;

    if p_new_min_balance < 0.00 then
        return 'minimum balance cannot be negative';
    end if;

    if (select account_type from accounts where account_id = p_account_id) = 'checking' 
	and p_new_min_balance > 0.00 then
        return 'error';
    end if;

    if p_new_status = 'closed' and (select current_balance from accounts 
	where account_id = p_account_id) > 0.00 then
        return 'error';
    end if;

    update accounts
    set
        account_status = p_new_status,
        min_balance = p_new_min_balance
    where account_id = p_account_id;

    return 'success';
end;
$$;

select update_account_info(22, 100.0 , 'open');

select update_account_info(1, 0.00,'closed');


create table transactions (
    transaction_id serial primary key,
    account_id int not null,
    transaction_type varchar(50) not null,
    amount numeric(15, 2) not null,
    transaction_date date,
    reference_id varchar(50) unique,
    terminal_id varchar(20) not null,
    transaction_status varchar(20) not null,
    check (transaction_type in ('Deposit', 'Withdrawal', 'Transfer'))                                              
);

select * from transactions;

create or replace function process_transaction(
    p_account_id int,
    p_type varchar,
    p_amount numeric,
    p_reference_id varchar,
    p_terminal_id varchar,
    p_status varchar
)
returns text
language plpgsql
as $$
begin
    if p_amount <= 0.00 then
        return 'error';
    end if;

    if p_type not in ('deposit', 'withdrawal', 'transfer') then
        return 'error';
    end if;

    if exists (select 1 from transactions where reference_id = p_reference_id) then
        return 'reference id already exists';
    end if;

    if p_status not in ('completed', 'pending', 'failed') then
        return 'invalid transaction status';
    end if;

    if p_terminal_id is null or p_terminal_id = '' then
        return 'erro';
    end if;
	
    if p_account_id is not null then
        return 'transaction passed all checks';
    end if;

end;
$$;

select process_transaction(1001,'deposit',-50.00,'REF1234567','ATM001','completed');

create or replace function find_branch_maximum_balance(
    p_branch_code varchar
)
returns numeric(15, 2)
language sql
as $$
    select
        max(current_balance)
    from
        accounts
    where
        branch_code = p_branch_code and account_status = 'open';
$$;

select find_branch_maximum_balance('HYD004');