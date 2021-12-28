CREATE PROCEDURE stage.sp_dp_SyncLog_Insert
								(
									@intJobsID			as int,
									@intFileLoadLogID	as int,
									@varTableName		as varchar(100),
									@RetVal				as varchar(50) OUTPUT
								)

AS


/******************************************************************
Purpose :	This Procedure will insert a record into the mapSyncLog to 
			monitor aggregate insert / updates to Campus
			
Inputs  :   @intJobsID 			- mapJobsID
			@intFileLoadLogID 	- LoadLogID of job being synced
			@varTableName	 	- Mapper Source Table Name
					
Returns :   @intSyncLogID		- Unique LogID for record created

Authors	:	Richard W Collins		03/24/2008

History:	
			
Notes:		

Sample:


DECLARE 	@intJobsID			int
DECLARE 	@intFileLoadLogID	int
DECLARE 	@varTableName		varchar(100)
DECLARE 	@RetVal				varchar(50)

SET			@intJobsID			=	2
SET			@intFileLoadLogID	=	2
SET			@varTableName		=	''

EXEC 		sp_dp_SyncLog_Insert	@intJobsID,
									@intFileLoadLogID,
									@varTableName,
									@RetVal	OUTPUT

PRINT @RetVal
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE @varSPName				varchar(500)


/*
DECLARE 	@intJobsID			int
DECLARE 	@intFileLoadLogID	int
DECLARE 	@varTableName		varchar(100)
DECLARE 	@intSyncLogID		int

SET			@intJobsID			=	2
SET			@intFileLoadLogID	=	2
SET			@varTableName		=	''
	
*/

SET NOCOUNT ON

DECLARE @intSyncLogID as int


BEGIN TRANSACTION

INSERT INTO mapSyncLog (mapJobsID, mapFileLoadLogID, SyncTable, Inserts,Updates,StartDate,EndDate)
SELECT	@intJobsID, @intFileLoadLogID, @varTableName,0,0,getdate(),null

IF(NOT EXISTS(SELECT * FROM mapSyncLog))
BEGIN

	SET @intSyncLogID = 0
END
ELSE
BEGIN
	
	SELECT 	@intSyncLogID = MAX(mapSyncLogID)
	FROM	mapSyncLog
	
END

COMMIT TRANSACTION

SET @RetVal = Cast(@intSyncLogID as varchar)



SET NOCOUNT OFF


RETURN


ERRORHANDLER:

	ROLLBACK TRANSACTION
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem querying the mapDataMover table'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
