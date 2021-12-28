CREATE PROCEDURE stage.sp_TrackChanges_834_DataIO_IncludeRequiredStatements
								(
								@intJobID 				as int,
								@intSourceSegmentID		as int,
								@intRequiredSegmentID	as int = -1
								)


AS


/******************************************************************
Purpose :	This Proc will set IncludeInFile flag to 1 for required segments

Inputs  :   JobID
			SourceSegmentID	
			RequiredSegmentID
		
Returns :   None

Authors	:	Bobby Viall			10/11/2010

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE	@varSourceTableName		varchar(255)
DECLARE	@varRequiredTableName	varchar(255)
DECLARE	@varSQL					varchar(5000)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(500)

SET @varStoredProc = 'sp_TrackChanges_834_DataIO_NoInclude'


SET NOCOUNT ON

IF	@intSourceSegmentID = @intRequiredSegmentID
	RETURN
	
	
SELECT 	@varSourceTableName = TableName
FROM   	mapSegment S
INNER JOIN mapTables T
	ON	S.mapTablesID		= T.mapTablesID
WHERE   mapSegmentID		= @intSourceSegmentID

IF	@intRequiredSegmentID = -1
	BEGIN
		DECLARE Csr CURSOR FOR
		SELECT	T.TableName, S.mapSegmentID
		FROM   	mapJobsSegment JS 
		INNER JOIN mapSegment S
			ON	JS.mapSegmentID		= S.mapSegmentID
		INNER JOIN mapTables T
			ON	S.mapTablesID		= T.mapTablesID
		WHERE   mapJobsID			= @intJobID
			AND	JS.ActiveSegment	= 1
			AND	S.mapSegmentID		!= @intSourceSegmentID
			AND	(	(	S.UsageType		= 'R'		--Required Segments
					AND	S.mapSegmentID	NOT IN (262,264,201,202,203,204,205,206,207,208,261,265,263)
					AND	S.mapSegmentID	< @intSourceSegmentID
					)
				OR
					(	S.mapSegmentID IN (209,210,215)
					)
				)

		OPEN Csr
		FETCH NEXT FROM Csr INTO @varRequiredTableName,@intRequiredSegmentID
		WHILE (@@fetch_status <> -1)
		BEGIN
			IF (@@FETCH_STATUS <> -2)
			BEGIN
				SET @varLogMsg = 'Update: Set IncludeInFile flag to 1 for required table when RequiredSegmentID = -1'

				SET	@varSQL = 'UPDATE	R
								SET		IncludeInFile	= 1
								FROM	' + @varSourceTableName + ' S 
								INNER JOIN ' + @varRequiredTableName + ' R
									ON	S.mapJobID		= R.mapJobID
									AND	S.MemberID		= R.MemberID
								WHERE	S.mapJobID		= ' + CAST(@intJobID as varchar) + '
									AND	S.mapSegmentID	= ' + CAST(@intSourceSegmentID as varchar) + '
									AND	R.mapSegmentID	= ' + CAST(@intRequiredSegmentID as varchar) + '
									AND	S.IncludeInFile = 1
									AND	R.IncludeInFile	= 0'	-- Make sure this is 0. If set to something else, we don't want to change it back to 1
				
				EXEC (@varSQL)
		
				IF @@ERROR != 0 
					BEGIN
						SET @intError = 1

						GOTO ERRORHANDLER
					END
			END
			
			FETCH NEXT FROM Csr INTO @varRequiredTableName,@intRequiredSegmentID
		END
		
		CLOSE Csr
		DEALLOCATE Csr	
	END
	
ELSE
	BEGIN
		SELECT 	@varRequiredTableName	= TableName
		FROM   	mapSegment S
		INNER JOIN mapTables T
			ON	S.mapTablesID			= T.mapTablesID
		WHERE   mapSegmentID			= @intRequiredSegmentID
		
		SET @varLogMsg = 'Update: Set IncludeInFile flag to1 for required tableRequiredSegmentID != -1'

		SET	@varSQL = '	UPDATE	R
						SET		IncludeInFile	= 1
						FROM	' + @varSourceTableName + ' S 
						INNER JOIN ' + @varRequiredTableName + ' R
							ON	S.mapJobID		= R.mapJobID
							AND	S.MemberID		= R.MemberID
						WHERE	S.mapJobID		= ' + CAST(@intJobID as varchar) + '
							AND	S.mapSegmentID	= ' + CAST(@intSourceSegmentID as varchar) + '
							AND	R.mapSegmentID	= ' + CAST(@intRequiredSegmentID as varchar) + '
							AND	S.IncludeInFile = 1
							AND	R.IncludeInFile	= 0'	--Make sure this is 0. If set to something else, we don't want to change it back to 1
				
		--Print @varSQL
		EXEC (@varSQL)
		
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 1

				GOTO ERRORHANDLER
			END
	END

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
