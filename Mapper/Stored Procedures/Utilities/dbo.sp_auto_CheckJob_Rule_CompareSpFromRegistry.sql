create procedure stage.sp_auto_CheckJob_Rule_CompareSpFromRegistry
(
	@intJobID int,
	@varKeyValue varchar(255),
	@Exists bit OUTPUT
)

as

/*************************************************************************
Purpose :	Returns a value indicating whether the stored procedure defined
			in the mapJobsRegistry (with a KeyValue = @varKeyValue) matches
			between RT and PROD
Inputs	:	intJobID - mapJobID/mapJobsID
			varKeyValue - the KeyValue to look for in the registry (e.g. sp_BATL_JobLogic)
			Exists - set to true when the stored proc does NOT match, false otherwise
Returns	:	
Created	:	06/13/2014
History	:	

declare @intJobID int = 3057
declare @Exists bit = 0
declare @varKeyValue varchar(255) = 'sp_test'

exec sp_auto_CheckJob_Rule_CompareSpFromRegistry
	@intJobID,
	@varKeyValue,
	@Exists output
*************************************************************************/

set nocount on

declare @spName varchar(255)
declare @varSPName varchar(255)
declare @varMessage varchar(255)

begin try

set @Exists = 0

select @spName = mjr.Value
from mapJobsRegistry mjr
	inner join mapJobs mj
		on mjr.mapJobsID = mj.mapJobsID
where mjr.mapJobsID = @intJobID
	and mjr.KeyValue = @varKeyValue
	
if exists
(	
	select diffs.*
	from
	(
		select 'PROD' as env, env1.* from
		(
			--in prod not in rt
			select distinct o.name, replace(replace(replace(replace(definition, char(10), char(32)), char(13), char(32)), ' ',''),'--execdba.stagetodbo','') as def
			from MapperP.sys.sql_modules m
				inner join MapperP.sys.objects o
					on m.object_id = o.object_id
			where o.name = @spName
			except
			select distinct o.name, replace(replace(replace(replace(definition, char(10), char(32)), char(13), char(32)), ' ',''),'--execdba.stagetodbo','') as def
			from Mapper_RT.sys.sql_modules m
				inner join Mapper_RT.sys.objects o
					on m.object_id = o.object_id
			where o.name = @spName
		) as env1
		
		union all
		
		select 'RT' as env, env2.* from
		(
			--in rt not in prod
			select distinct o.name, replace(replace(replace(replace(definition, char(10), char(32)), char(13), char(32)), ' ',''),'--execdba.stagetodbo','') as def
			from Mapper_RT.sys.sql_modules m
				inner join Mapper_RT.sys.objects o
					on m.object_id = o.object_id
			where o.name = @spName
			except
			select distinct o.name, replace(replace(replace(replace(definition, char(10), char(32)), char(13), char(32)), ' ',''),'--execdba.stagetodbo','') as def
			from MapperP.sys.sql_modules m
				inner join MapperP.sys.objects o
					on m.object_id = o.object_id
			where o.name = @spName
		) as env2
	) as diffs
)
begin
	set @Exists = 1
end

end try
begin catch
	
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	-- store the error message in the var
	select @varMessage = 'error number is:' + + cast(error_number()  as varchar) + ';error message is: ' + error_message() + ';error at line:' + cast(error_line()  as varchar)
	
	--this will raise the error with the sp name :: error message set above
	set @varMessage = @varSPName + ' :: ' + isnull(@varMessage,'')

	raiserror(@varMessage, 16, 1)

end catch;

go
dba.stagetodbo
go
