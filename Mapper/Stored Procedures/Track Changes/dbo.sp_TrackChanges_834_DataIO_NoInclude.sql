CREATE PROCEDURE stage.sp_TrackChanges_834_DataIO_NoInclude
								(
								@intClientID		as int,
								@intJobID 			as int,
								@intJobRunLogID		as int,
								@intTestMode 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will set the IncludeInFile flag to 0

Inputs  :   ClientID
			JobID
			JobRunLogID
			TestMode
		
Returns :   None

Authors	:	Bobby Viall			10/11/2010

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@varSQL			varchar(5000)

DECLARE @varStoredProc	varchar(200)
DECLARE @varLogMsg		varchar(500)

SET @varStoredProc = 'sp_TrackChanges_834_DataIO_NoInclude'


SET @varLogMsg = 'Cursor: Table names and segment IDs'

DECLARE Csr CURSOR FOR
SELECT	T.TableName, S.mapSegmentID
FROM   	mapJobsSegment JS 
INNER JOIN mapSegment S
	ON	JS.mapSegmentID		= S.mapSegmentID
INNER JOIN mapTables T
	ON	S.mapTablesID		= T.mapTablesID
WHERE   mapJobsID			= @intJobID
	AND	JS.ActiveSegment	= 1
	AND	S.mapSegmentID		NOT IN (262,264,201,202,203,204,205,206,207,208,261,265,263)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END



SET @varLogMsg = 'Update: Set IncludeInFile = 0'

DECLARE	@varTableName	varchar(255), 
		@intSegmentID	int

SET NOCOUNT ON
OPEN Csr
FETCH NEXT FROM Csr INTO @varTableName, @intSegmentID
WHILE (@@fetch_status <> -1)
	BEGIN
		IF (@@FETCH_STATUS <> -2)
			BEGIN
    			SET	@varSQL = '	UPDATE	' + @varTableName + '
								SET		IncludeInFile	= 0
								WHERE	mapJobID		= ' + CAST(@intJobID as varchar) + '
									AND	mapSegmentID	= ' + CAST(@intSegmentID as varchar) + '
									AND	IncludeInFile	= 1'

  				EXEC (@varSQL)
  				
  				IF @@ERROR != 0 
					BEGIN
						SET @intError = 1
						GOTO ERRORHANDLER
					END
					
			END
			
		FETCH NEXT FROM Csr INTO @varTableName, @intSegmentID
	END
	
CLOSE Csr
DEALLOCATE Csr

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

RETURN



ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
