CREATE    PROCEDURE [transfer_SP_Mapper]
AS 
set nocount off
SET CONCAT_NULL_YIELDS_NULL OFF
declare @return as integer set @return = 0  
-- @return error = nnn,nnn,nnn error in units = step 1 error, 
--                              in thousands = step 2 error
declare @sql as nvarchar(500)
declare @owner as varchar(128)
declare @sp as varchar(128)
declare @stageID as smallint
declare @wdate as datetime set @wdate = getdate()
--select @wdate
--******************************************************************************************
-- staging owner name and id
set @owner = 'eeMapper.'
set @stageID = 5
-- create temp table with staging stored procedure names
SELECT name into #spname
from sysobjects where type = 'p' and uid = @stageID 
select * from #spname
-- check for any staging stored procs - exit if 0 found
if (select count(*) from #spname) = 0
begin
	drop table #spname
        --RETURN(9999)  -- no staging SPs to change owner
--	insert into ADMAUDITD.dbo.TADM01_AUD (N_STAGE, T_SMT_SQL, D_AVY_SCH, C_ERR, C_RETURN)
--	values(@owner, 'no stored procedures to migrate', @wdate, 0, 9999)
	RETURN
end
insert into DADMTAUDITD.dbo.TADM01_AUD (N_STAGE, T_SMT_SQL, D_AVY_SCH, C_ERR, C_RETURN)
values(@owner, 'begin stored procedure migration', @wdate, 0, 0)
--declare @wserror as integer set @wserror = 0
--declare @wsrowct as integer set @wsrowct = 0
BEGIN TRANSACTION rename_stage
-- ****************************************************************************************
-- Step 1. drop any existing dbo stored procedures with the same name as staging sp name
declare user_cursor CURSOR for 
select  user_sp.name
from sysobjects user_sp inner join #spname stage_sp 
on user_sp.name = stage_sp.name 
where user_sp.type = 'p' 
and user_sp.uid = 1
-- if no DBO sp then all staging sp are new skip this step
if (select count(*) from sysobjects a inner join #spname b   
on a.name = b.name 
where a.type = 'p' 
and a.uid = 1) > 0
BEGIN
	open user_cursor
	FETCH NEXT FROM user_cursor
	INTO @sp
	while (@@FETCH_Status = 0) 
	begin 
		set @sql = N'drop procedure [dbo].[' + @sp + ']'
		exec sp_executesql @sql
		if (@@ERROR = 0)  
			begin	
	  		insert into DADMTAUDITD.dbo.TADM01_AUD (N_STAGE, T_SMT_SQL, D_AVY_SCH, C_ERR, C_RETURN)
			values(@owner, @sql, @wdate, @@ERROR, @return)
		end
		else
		begin
			set @return = (@return + 1)
			insert into DADMTAUDITD.dbo.TADM01_AUD (N_STAGE, T_SMT_SQL, D_AVY_SCH, C_ERR, C_RETURN)
			values(@owner, @sql, @wdate, @@ERROR, @return)
		end
		FETCH NEXT FROM user_cursor
		INTO @sp
   	end
	close user_cursor
END
deallocate user_cursor
-- Step 2. RENAME STAGING AREA STORED PROCEDURES TO DBO OWNER
declare user_cursor CURSOR for
--select 'exec sp_changeobjectowner' + ' "navstaged.' + name + '"' + ',' + '"dbo"' 
SELECT name 
from #spname
if (select count(*) from sysobjects where type = 'p' and uid = @stageID) > 0
BEGIN
	open user_cursor
	FETCH NEXT FROM user_cursor
	INTO @sp
while (@@FETCH_Status = 0) 
	begin 
		set @sql =  rtrim(@owner) + rtrim(@sp)   
		exec sp_changeobjectowner @sql, 'dbo'
		if (@@ERROR = 0 )  
		begin
	  		insert into DADMTAUDITD.dbo.TADM01_AUD (N_STAGE, T_SMT_SQL, D_AVY_SCH, C_ERR, C_RETURN)
			values(@owner, 'owner change - ' + @sql, @wdate, @@ERROR, @return)
		end
		else
		begin
			set @return = (@return + 1000)
			insert into DADMTAUDITD.dbo.TADM01_AUD (N_STAGE, T_SMT_SQL, D_AVY_SCH, C_ERR, C_RETURN)
			values(@owner, 'owner change - ' + @sql, @wdate, @@ERROR, @return)
		end
-- insert grant statements
-- repeat this set for each NT group you need to grant permissions
		set @sql = N'GRANT  EXECUTE  ON [dbo].[' + @sp + '] TO [eeMapper]'
		exec sp_executesql @sql
			if (@@ERROR = 0) 
			begin
	  			insert into DADMTAUDITD.dbo.TADM01_AUD (N_STAGE, T_SMT_SQL, D_AVY_SCH, C_ERR, C_RETURN)
				values(@owner, @sql, @wdate, @@ERROR, @return)
			end
			else
			begin
				set @return = (@return + 1000000)
				insert into DADMTAUDITD.dbo.TADM01_AUD (N_STAGE, T_SMT_SQL, D_AVY_SCH, C_ERR, C_RETURN)
				values(@owner, @sql, @wdate, @@ERROR, @return)
			end
		set @sql = N'GRANT  EXECUTE  ON [dbo].[' + @sp + '] TO [UP\C3B2A1DEVUA]'
		exec sp_executesql @sql
			if (@@ERROR = 0) 
			begin
	  			insert into DADMTAUDITD.dbo.TADM01_AUD (N_STAGE, T_SMT_SQL, D_AVY_SCH, C_ERR, C_RETURN)
				values(@owner, @sql, @wdate, @@ERROR, @return)
			end
			else
			begin
				set @return = (@return + 1000000)
				insert into DADMTAUDITD.dbo.TADM01_AUD (N_STAGE, T_SMT_SQL, D_AVY_SCH, C_ERR, C_RETURN)
				values(@owner, @sql, @wdate, @@ERROR, @return)
			end
		set @sql = N'GRANT  EXECUTE  ON [dbo].[' + @sp + '] TO [PROVCO\ETCHADevelopment]'
		exec sp_executesql @sql
			if (@@ERROR = 0) 
			begin
	  			insert into DADMTAUDITD.dbo.TADM01_AUD (N_STAGE, T_SMT_SQL, D_AVY_SCH, C_ERR, C_RETURN)
				values(@owner, @sql, @wdate, @@ERROR, @return)
			end
			else
			begin
				set @return = (@return + 1000000)
				insert into DADMTAUDITD.dbo.TADM01_AUD (N_STAGE, T_SMT_SQL, D_AVY_SCH, C_ERR, C_RETURN)
				values(@owner, @sql, @wdate, @@ERROR, @return)
			end
-- end of permissions	
		FETCH NEXT FROM user_cursor
		INTO @sp
-- end of set for permissions
   	end
	close user_cursor
END
deallocate user_cursor
-- ************************************************************************************************
-- when errors - insert sql statements into the DB after roll back of activity
-- ************************************************************************************************
if @return <> 0
begin
rollback transaction rename_stage
insert into DADMTAUDITD.dbo.TADM01_AUD (N_STAGE, T_SMT_SQL, D_AVY_SCH, C_ERR, C_RETURN)
values(@owner, '** The sql statement(s) that were rolled back **', @wdate, @@ERROR, @return)
if (select count(*) from sysobjects a inner join #spname b   
on a.name = b.name 
where a.type = 'p' 
and a.uid = 1) > 0
BEGIN
	open user_cursor
	FETCH NEXT FROM user_cursor
	INTO @sp
	while (@@FETCH_Status = 0) 
	begin 
		set @sql = N'drop procedure [dbo].[' + @sp + ']'
	  		insert into DADMTAUDITD.dbo.TADM01_AUD (N_STAGE, T_SMT_SQL, D_AVY_SCH, C_ERR, C_RETURN)
			values(@owner, @sql, @wdate, @@ERROR, @return)
		FETCH NEXT FROM user_cursor
		INTO @sp
   	end
	close user_cursor
END
deallocate user_cursor
-- Step 2. RENAME STAGING AREA STORED PROCEDURES TO DBO OWNER
declare user_cursor CURSOR for
--select 'exec sp_changeobjectowner' + ' "navstaged.' + name + '"' + ',' + '"dbo"' 
SELECT name 
from #spname
if (select count(*) from sysobjects where type = 'p' and uid = @stageID) > 0
BEGIN
	open user_cursor
	FETCH NEXT FROM user_cursor
	INTO @sp
	while (@@FETCH_Status = 0) 
	begin 
		set @sql =  rtrim(@owner) + rtrim(@sp)   
	  	insert into DADMTAUDITD.dbo.TADM01_AUD (N_STAGE, T_SMT_SQL, D_AVY_SCH, C_ERR, C_RETURN)
		values(@owner, 'owner change - ' + @sql, @wdate, @@ERROR, @return)
-- insert grant statements
-- repeat this set for each NT group you need to grant permissions
		set @sql = N'GRANT  EXECUTE  ON [dbo].[' + @sp + '] TO [eeMapper]'
	  	insert into DADMTAUDITD.dbo.TADM01_AUD (N_STAGE, T_SMT_SQL, D_AVY_SCH, C_ERR, C_RETURN)
		values(@owner, @sql, @wdate, @@ERROR, @return)
		set @sql = N'GRANT  EXECUTE  ON [dbo].[' + @sp + '] TO [UP\C3B2A1DEVUA]'
	  	insert into DADMTAUDITD.dbo.TADM01_AUD (N_STAGE, T_SMT_SQL, D_AVY_SCH, C_ERR, C_RETURN)
		values(@owner, @sql, @wdate, @@ERROR, @return)
		set @sql = N'GRANT  EXECUTE  ON [dbo].[' + @sp + '] TO [PROVCO\ETCHADevelopment]'
	  	insert into DADMTAUDITD.dbo.TADM01_AUD (N_STAGE, T_SMT_SQL, D_AVY_SCH, C_ERR, C_RETURN)
		values(@owner, @sql, @wdate, @@ERROR, @return)
		FETCH NEXT FROM user_cursor
		INTO @sp
-- end of set for permissions
   	end
	close user_cursor
END
deallocate user_cursor
insert into DADMTAUDITD.dbo.TADM01_AUD (N_STAGE, T_SMT_SQL, D_AVY_SCH, C_ERR, C_RETURN)
values(@owner, 'ERRORS exist - end stored procedures to migrate ', @wdate, 9, @return)
--select @return
drop table #spname
RETURN(@return)
end
commit transaction rename_stage
insert into DADMTAUDITD.dbo.TADM01_AUD (N_STAGE, T_SMT_SQL, D_AVY_SCH, C_ERR, C_RETURN)
values(@owner, 'GOOD EOJ - end stored procedures to migrate', @wdate, 0, 0)
drop table #spname
--select @return
return(@return)

go
dba.stagetodbo
go
