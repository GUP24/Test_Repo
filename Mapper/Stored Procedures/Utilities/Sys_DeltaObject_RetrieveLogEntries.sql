CREATE PROCEDURE [dbo].[Sys_DeltaObject_RetrieveLogEntries] 
     @DbServer VARCHAR(50)
	,@DbName VARCHAR(50)
	,@ObjectTypes VARCHAR(10)
AS
BEGIN
set nocount on

/********************************************************************************************************************
Date		:	12/8/15
Author		:	Huse
Description	:	Used by Sql delta viewer

MODIFICATION – HISTORY
Date		Change Request	Developer		Description
								
*********************************************************************************************************************/
--------------------------------------------------------------

-- Get all current version of records with EndTimeStamp as Null
SELECT ObjectId, DbServer, DbName, ObjectType, ObjectOwner, ObjectName,
        CONVERT(DATETIME,StartTimestamp,101) AS ChangeTimestamp 
       ,ChangeType ='CURRENT'
		INTO #tmpCurrent	   
	FROM Sys_ObjectLog
	WHERE DbServer LIKE @DbServer
    AND DbName LIKE @DbName
    AND CHARINDEX(LEFT(ObjectType,1),@ObjectTypes)>0
    AND EndTimestamp is NULL
    ORDER BY ObjectType, ObjectOwner, ObjectName, StartTimestamp ASC
    
--- Below Select is to findout any Previous version of Scripts available for Current Version    
SELECT s.ObjectId, s.DbServer, s.DbName, s.ObjectType, s.ObjectOwner, s.ObjectName,
       CONVERT(DATETIME,StartTimestamp,101) AS ChangeTimestamp, 
		CASE WHEN s.ChangeType NOT LIKE 'DELETED'
		      THEN  'PREVIOUS'
		       ELSE s.ChangeType 
		 END as ChangeType INTO #tmpPrevious
	  FROM Sys_ObjectLog s JOIN #tmpCurrent t on s.ObjectType=t.ObjectType
      AND s.ObjectName=t.ObjectName
      and s.ObjectOwner=t.ObjectOwner
	WHERE s.DbServer LIKE @DbServer
    AND s.DbName LIKE @DbName
    AND s.EndTimestamp is NOT NULL
    ORDER BY ObjectType, ObjectOwner, ObjectName, s.StartTimestamp ASC
    
SELECT ObjectId, DbServer, DbName, ObjectType, ObjectOwner, ObjectName,ChangeTimestamp,ChangeType from #tmpCurrent
     UNION ALL
SELECT ObjectId, DbServer, DbName, ObjectType, ObjectOwner, ObjectName,ChangeTimestamp,ChangeType from #tmpPrevious

--Delete Temparary Tables Used
DROP TABLE #tmpCurrent
DROP TABLE #tmpPrevious

END

go
dba.stagetodbo
go
