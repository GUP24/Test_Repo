
create procedure [dbo].[sp_get_EmailBodySubjectIDs](	@intMapJobsID as int,
														@intEmailType		as int
														)
										
as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:			10-6-2011
** AUTHOR: 					Ben Knox
** PURPOSE: 				Retrieve subject id and body id from given job
**
*/

set nocount on

declare @intSubjectID as int
declare @intBodyID as int

select @intSubjectID = emailSubjectID, @intBodyID = emailBodyID from mapJobsEmailBodySubjectToMappings 
where mapJobsID = @intMapJobsID 
and eeEmailTypesID = @intEmailType 

if(@intSubjectID is null)
begin
   select @intSubjectID = emailSubjectID, @intBodyID = emailBodyID from mapJobsEmailBodySubjectToMappings 
   where mapJobsID = -1 
   and eeEmailTypesID = @intEmailType 
end

select @intSubjectID as emailSubjectID, @intBodyID as emailBodyID
END

go
dba.stagetodbo
go
