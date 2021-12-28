CREATE PROCEDURE stage.sp_TrackChanges_834_IncludeRequiredStatements
								(
								@intJobsID 				as int,
								@intSourceSegmentID		as int,
								@intRequiredSegmentID	as int = -1
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE	@varSourceTableName		varchar(255)
DECLARE	@varRequiredTableName	varchar(255)
DECLARE	@varSQL					varchar(5000)

SET NOCOUNT ON

IF	@intSourceSegmentID = @intRequiredSegmentID
	RETURN
	
SELECT 	@varSourceTableName = TableName
FROM   	mapSegment S
		INNER JOIN mapTables T
			ON S.mapTablesID = T.mapTablesID
WHERE   mapSegmentID = @intSourceSegmentID

IF	@intRequiredSegmentID = -1
	BEGIN
	
		DECLARE Csr CURSOR FOR
		SELECT	T.TableName, S.mapSegmentID
		FROM   	mapJobsSegment JS 
				INNER JOIN mapSegment S
					ON JS.mapSegmentID = S.mapSegmentID
				INNER JOIN mapTables T
					ON S.mapTablesID = T.mapTablesID
		WHERE   mapJobsID = @intJobsID
		AND		JS.ActiveSegment = 1
		AND		S.mapSegmentID != @intSourceSegmentID
		AND		(
					
					(
							S.UsageType = 'R'		--Required Segments
					AND		S.mapSegmentID NOT IN (62,64,1,2,3,4,5,6,7,8,61,65,63)
					AND		S.mapSegmentID < @intSourceSegmentID
					)
				OR
					(
						S.mapSegmentID IN (9,10,15)
					)
				)

		OPEN Csr
		FETCH NEXT FROM Csr INTO @varRequiredTableName,@intRequiredSegmentID
		WHILE (@@fetch_status <> -1)
		BEGIN

			IF (@@FETCH_STATUS <> -2)

			BEGIN

				SET	@varSQL = 'UPDATE	R
								SET		IncludeInFile = 1
								FROM	' + @varSourceTableName + ' S 
											INNER JOIN ' + @varRequiredTableName + ' R
												ON S.mapJobsID = R.mapJobsID
												AND	S.MapperID = R.MapperID
								WHERE	S.mapJobsID = ' + CAST(@intJobsID as varchar) + '
								AND		S.mapSegmentID = ' + CAST(@intSourceSegmentID as varchar) + '
								AND		R.mapSegmentID = ' + CAST(@intRequiredSegmentID as varchar) + '
								AND		S.IncludeInFile = 1
								AND		R.IncludeInFile = 0'	--Make sure this is 0. If set to something else, we don't want to change it back to 1
				
				--Print @varSQL
				Exec (@varSQL)

			END
			FETCH NEXT FROM Csr INTO @varRequiredTableName,@intRequiredSegmentID

		END
		CLOSE Csr
		DEALLOCATE Csr
	
	END
ELSE
	BEGIN
	
		SELECT 	@varRequiredTableName = TableName
		FROM   	mapSegment S
				INNER JOIN mapTables T
					ON S.mapTablesID = T.mapTablesID
		WHERE   mapSegmentID = @intRequiredSegmentID
		
		SET	@varSQL = 'UPDATE	R
						SET		IncludeInFile = 1
						FROM	' + @varSourceTableName + ' S 
									INNER JOIN ' + @varRequiredTableName + ' R
										ON S.mapJobsID = R.mapJobsID
										AND	S.MapperID = R.MapperID
						WHERE	S.mapJobsID = ' + CAST(@intJobsID as varchar) + '
						AND		S.mapSegmentID = ' + CAST(@intSourceSegmentID as varchar) + '
						AND		R.mapSegmentID = ' + CAST(@intRequiredSegmentID as varchar) + '
						AND		S.IncludeInFile = 1
						AND		R.IncludeInFile = 0'	--Make sure this is 0. If set to something else, we don't want to change it back to 1
				
		--Print @varSQL
		Exec (@varSQL)
		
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
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
