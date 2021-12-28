CREATE PROCEDURE [Stage].[sp_834_BuildShapeQuery]
								(
								@intEmployersID 	int, 
								@intJobsID 			int
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	Thuy Bui					06/21/2004	Modified
													Added FAST_FORWARD to cursor creation.

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@intLoopID			int
DECLARE	@intProcessFlag		int
DECLARE	@intSegmentID		int

DECLARE	@intTempLoopID		int
DECLARE	@intTempSegmentID	int
DECLARE	@varTableA			varchar(255)
DECLARE	@varTableB			varchar(255)
DECLARE	@varSQL				varchar(5000)
DECLARE @varJoin			varchar(1000)
DECLARE	@varSetST			varchar(100)

DECLARE	@tinyJMapperID		tinyint
DECLARE	@tinyJProductID		tinyint
DECLARE	@tinyJAdditionalInfo	tinyint

DECLARE	@numIsaRecordID		numeric
DECLARE	@numGsRecordID		numeric
DECLARE	@numStRecordID		numeric
DECLARE	@numParentRecordID	numeric

SET	@intProcessFlag = 0


DECLARE CsrLoop CURSOR FAST_FORWARD FOR

SELECT	mapLoopID
FROM   	mapLoop    
ORDER BY
		ProcessOrder


SET NOCOUNT ON

OPEN CsrLoop

FETCH NEXT FROM CsrLoop INTO @intLoopID

WHILE (@@fetch_status <> -1)
BEGIN
    IF (@@FETCH_STATUS <> -2)
		BEGIN
			/**********************************
			Open the list of Segments for
				the specified Loop
			**********************************/
			DECLARE CsrSegment CURSOR FAST_FORWARD FOR

			SELECT	mapSegmentID
			FROM    mapLoopSegment
			WHERE   mapLoopID = @intLoopID
			ORDER BY
					ProcessOrder

			SET NOCOUNT ON

			OPEN CsrSegment

			FETCH NEXT FROM CsrSegment INTO @intSegmentID

			WHILE (@@fetch_status <> -1)
			BEGIN
				IF (@@FETCH_STATUS <> -2)
				BEGIN
						/********
							--See if we are the first Segment in the Loop
						********/
						IF Exists (SELECT	*
									FROM	mapLoopSegment
									WHERE	@intSegmentID IN
											(	
												SELECT	TOP 1 mapSegmentID
												FROM	mapLoopSegment
												WHERE	mapLoopID = @intLoopID
											)
									)
							BEGIN

								--WE must pull the First Segment from the Prior Loop to Update the Values
								SELECT	DISTINCT @intTempLoopID = L.ParentLoopID
								FROM	mapLoopSegment LS
										INNER JOIN mapLoop L ON LS.mapLoopID = L.mapLoopID
								WHERE	LS.mapSegmentID = @intSegmentID

								SELECT	TOP 1 @intTempSegmentID = mapSegmentID
								FROM	mapLoopSegment
								WHERE	mapLoopID = @intTempLoopID
								ORDER BY
										ProcessOrder

							END
						ELSE
							BEGIN
								--We are NOT the first segment in the Loop - Therefore we will use the info
									--from the first segment in this Loop

								SELECT	TOP 1 @intTempSegmentID = mapSegmentID
								FROM	mapLoopSegment
								WHERE	mapLoopID = @intLoopID
								ORDER BY
										ProcessOrder

							END

						/************************************
							Update the Table
						************************************/
						--Get the Table Names
						SELECT	@varTableA = TableName,
								@tinyJMapperID = JoinMapperID,
								@tinyJProductID = JoinProductBAFFCode,
								@tinyJAdditionalInfo = JoinAdditionalInformation
						FROM	mapSegment S
								INNER JOIN mapTables T ON S.mapTablesID = T.mapTablesID
						WHERE	mapSegmentID = @intSegmentID

						SELECT	@varTableB = TableName
						FROM	mapSegment S
								INNER JOIN mapTables T ON S.mapTablesID = T.mapTablesID
						WHERE	mapSegmentID = @intTempSegmentID

						--Get the Join Field to Use
						SET	@varJoin = ''
						IF	@tinyJMapperID = 1
							SET	@varJoin = @varJoin + ' AND ISNULL(A.MapperID,'''') = ISNULL(B.MapperID,'''') '
						IF 	@tinyJProductID = 1
							SET	@varJoin = @varJoin + ' AND ISNULL(A.ProductBAFFCode,'''') = ISNULL(B.ProductBAFFCode,'''') '
						IF	@tinyJAdditionalInfo = 1
							SET	@varJoin = @varJoin + ' AND ISNULL(A.AdditionalInformation,'''') = ISNULL(B.AdditionalInformation,'''') '

						IF	@intSegmentID = 9	--This is the INS just after the ST Loop
							SET	@varSetST = ' [StRecordID] = B.[ParentRecordID], '
						ELSE
							SET	@varSetST = ' [StRecordID] = B.[StRecordID], '


						SET @varSQL = 'UPDATE 	A
										SET		[IsaRecordID] = B.[IsaRecordID], 
												[GsRecordID] = B.[GsRecordID],
												' + @varSetST + '
												[ParentRecordID] = B.[RecordID]
										FROM	' + @varTableA + ' A
												INNER JOIN ' + @varTableB + ' B 	ON A.mapJobsID = B.mapJobsID ' 
																					+ @varJoin + '
										WHERE	A.mapJobsID = ' + CAST(@intJobsID as varchar) + '
										AND		A.mapSegmentID = ' + CAST(@intSegmentID as varchar) + '
										AND		B.mapSegmentID = ' + CAST(@intTempSegmentID as varchar)

						Exec (@varSQL)
						--Print (@varSQL)


				END
			FETCH NEXT FROM CsrSegment INTO @intSegmentID

		END
		CLOSE CsrSegment
		DEALLOCATE CsrSegment

    END
    FETCH NEXT FROM CsrLoop INTO @intLoopID
    
END
CLOSE CsrLoop
DEALLOCATE CsrLoop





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
GO
Exec DBA.StagetoDBO
GO