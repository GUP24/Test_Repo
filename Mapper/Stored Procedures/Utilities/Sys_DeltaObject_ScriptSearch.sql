-- =============================================
-- Author:		Huse
-- Create date: 12/8/15
-- Description:	Searches delta object scripts.
-- =============================================
CREATE procedure stage.[Sys_DeltaObject_ScriptSearch]
@DbServer VARCHAR(50)  
 ,@DbName VARCHAR(50)  
 ,@SearchScript VARCHAR(Max)  
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

  SELECT ObjectId, DbServer, DbName, ObjectType, ObjectOwner, ObjectName,
          CONVERT(DATETIME,StartTimestamp,101) AS ChangeTimestamp,ChangeType ='CURRENT' into #tmpCurrent
              from dbo.Sys_ObjectLog Main 
     where Main.DbServer LIKE @DbServer 
           and Main.DbName LIKE @DbName
           and Main.Script like '%' + @SearchScript +'%'
           AND EndTimestamp is NULL
  ORDER BY ObjectType, ObjectOwner, ObjectName, StartTimestamp ASC
           
 SELECT s.ObjectId, s.DbServer, s.DbName, s.ObjectType, s.ObjectOwner, s.ObjectName,
          CONVERT(DATETIME,s.StartTimestamp,101) AS ChangeTimestamp,ChangeType='PREVIOUS' into #tmpPrevious
              FROM Sys_ObjectLog s JOIN #tmpCurrent t on s.ObjectType=t.ObjectType
      AND s.ObjectName=t.ObjectName
      and s.ObjectOwner=t.ObjectOwner
	WHERE s.DbServer LIKE @DbServer
    AND s.DbName LIKE @DbName
    and s.Script like '%' + @SearchScript +'%'
    AND s.EndTimestamp is NOT NULL
    ORDER BY ObjectType, ObjectOwner, ObjectName, s.StartTimestamp ASC

           
 SELECT ObjectId, DbServer, DbName, ObjectType, ObjectOwner, ObjectName,ChangeTimestamp,ChangeType from #tmpCurrent
     UNION ALL
SELECT ObjectId, DbServer, DbName, ObjectType, ObjectOwner, ObjectName,ChangeTimestamp,ChangeType from #tmpPrevious

--Delete Temparary Tables Used
DROP TABLE #tmpCurrent
DROP TABLE #tmpPrevious
END
GO
dba.stagetodbo
go
