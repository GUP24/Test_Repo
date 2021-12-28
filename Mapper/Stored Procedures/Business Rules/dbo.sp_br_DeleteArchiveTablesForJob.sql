--EXEC DBA.StageToDBO
  
/*
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_DeleteArchiveTablesForJob]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_DeleteArchiveTablesForJob]
GO
*/


CREATE PROCEDURE [STAGE].[sp_br_DeleteArchiveTablesForJob]
								(
								@intEmployersID 			int, 
								@intJobsID 					int,
								@intPrintOnly				int	= 0
								)

AS


/******************************************************************
Purpose :	This Proc will delete the archive data out table for the Ancient history job

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins	10/23/2008

History:	

Notes:		

Sample:

DECLARE	@intEmployersID 	int
DECLARE	@intJobsID 			int
DECLARE	@intDeleteAll 		int
DECLARE	@intPrintOnly 		int

SET		@intEmployersID	=	92
SET		@intJobsID		=	1222
SET		@intPrintOnly	=	1


EXEC 	sp_br_DeleteArchiveTablesForJob @intEmployersID, @intJobsID, @intPrintOnly



*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@varSQL					varchar(8000)
DECLARE	@varTableName			varchar(500)
DECLARE	@intMapFileFormatsID	int
DECLARE @intLogLoadID			int

DECLARE @intRecordCount			int
DECLARE @intTotalRecordCount	int

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


/*

DECLARE @intEmployersID 		int, 
		@intJobsID 				int,
		@intPrintOnly			int

SELECT	@intEmployersID 		= xxx, 
		@intJobsID 				= xxx,
		@intPrintOnly			= 1
		
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_br_DeleteArchiveTablesForJob'




SET @intRecordCount = 0
SET @intTotalRecordCount = 0


/*************************************************************************
	Get current Load Log ID for this job
*************************************************************************/
EXEC sp_dp_GetCurrentLoadLogID @intJobsID, @intLogLoadID OUTPUT

/*************************************************************************
	Create Temp table to hold all tables for this interface
*************************************************************************/
CREATE TABLE #t
(
	RecordID			int		Identity(1,1)	NOT NULL,
	mapFileFormatsID	int 					NULL
)


INSERT INTO #t (mapFileFormatsID)
SELECT 	mapFileFormatsID
FROM 	mapJobsFileFormats
WHERE 	mapJobsID = @intJobsID
AND 	[Active]=1


SELECT 	@intTotalRecordCount	=	Count(*)
FROM	#t


WHILE (@intRecordCount < @intTotalRecordCount)
	BEGIN

		SET	@intRecordCount = @intRecordCount + 1
		--Get the Table Name and the Archive Table Name

		SELECT 	
				DISTINCT
				@varTableName = ArchiveTableName
		FROM 	mapTables MT
				INNER JOIN mapFieldFormats MFF 
					ON 	MT.[mapTablesID] 		= 	MFF.[mapTablesID]
				INNER JOIN #t t					
					ON	t.[mapFileFormatsID]	= 	MFF.[mapFileFormatsID]
		WHERE 	t.[RecordID] = @intRecordCount

		SET	@varSQL = '
						DELETE
						FROM	' + @varTableName + '
						WHERE	mapJobsID = ' + CAST(@intJobsID as varchar)


		IF @intPrintOnly = 1
			Print	(@varSQL)
		ELSE
			EXEC	(@varSQL)


	END -- WHILE (@intRecordCount < @intTotalRecordCount)


RETURN




