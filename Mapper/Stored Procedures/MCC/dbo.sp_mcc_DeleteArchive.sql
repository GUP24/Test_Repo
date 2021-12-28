   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_mcc_DeleteArchive]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_mcc_DeleteArchive]
GO



CREATE PROCEDURE [dbo].[sp_mcc_DeleteArchive]
	(
			@intJobsID as int,
			@intPrintSQLOnly as int = 0

     )  
  
AS  
  
  
/******************************************************************  
Purpose : 	This Proc will delete data from all archive tables for 
			a specified job
			
	
  
  
Inputs  :   JobsID,
			mccLoginID
    
Returns :   (none)
 
  
Authors :  Richard W Collins	12/12/2007
  
History:   
  
Notes:    
  
Sample:  
  
exec  sp_mcc_DeleteArchive 1000
*******************************************************************/  
  
DECLARE @intError  int  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
  
DECLARE @intCount  int      
DECLARE @intTotal  int    
DECLARE @varSQL as varchar(8000)
DECLARE @varJobsID as varchar(10)



/*  
DECLARE @intJobsID  as int 
DECLARE @intmccLoginID as int
  
SET  @intJobsID = 1000
SET @intmccLoginID = 40

*/  
  
SET NOCOUNT ON

CREATE TABLE #MT
(
	RecordID int identity(1,1),
	mapTablesID int,
	ArchiveTableName varchar(255),
	ArchiveTableNameHistory varchar(255)
)

INSERT INTO #MT (mapTablesID, ArchiveTableName)
SELECT DISTINCT MT.mapTablesID, MT.ArchiveTableName
FROM mapTables MT  
  INNER JOIN mapFieldFormats MFF ON MT.mapTablesID = MFF.mapTablesID  
  INNER JOIN mapJobsFileFormats JFF ON MFF.mapFileFormatsID = JFF.mapFileFormatsID  
WHERE mapJobsID = @intJobsID  	

SELECT @intTotal = COUNT(*)
FROM #MT

SET @intCount = 0

SET @varJobsID = CAST(@intJobsID as varchar)

WHILE(@intCount < @intTotal)
BEGIN


	SET @intCount = @intCount + 1
	
	SELECT @varSQL = 'DELETE FROM ' + ArchiveTableName + ' WHERE mapJobsID = ' + @varJobsID 
	FROM #MT t
	WHERE t.RecordID = @intCount
	
	IF(@intPrintSQLOnly = 1)
		PRINT (@varSQL)
	ELSE
		EXEC (@varSQL)
		

END

SET NOCOUNT OFF





GO

