CREATE PROCEDURE stage.sp_834_Update_Linked_RecordID
								(
								@intEmployersID 				int, 
								@intJobsID 						int,
								@intStartingLoop				int,
								@intReCurse						int = 0,
								@intJoinAllOnAdditionalInfo 	int	= 0,
								@intPrintSQLOnly 				int = 0
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   	EmployersID
			JobID
		
Returns :   	None

Authors	:	Christopher Richards		$Date

History:	Thuy Bui		06/21/2004	Modified
			Added FAST_FORWARD for cursor creation

			Nathan Johnson		08/05/2004	Modified
			Fixed bug in the >10000 segment logic (TD #1315).
	
			Nathan Johnson		09/29/2004	Modified
			Added logic to create duplicate BGN, N1, etc., if duplicate ST
			loops are created.  Also added code to correct the GE count. 

			Nathan Johnson		03/22/2005	Modified
			Altered the "Fix Family" logic to correct an SE count issue
			per TD #3547.
		
			Richard W Collins	07/07/2005	Modified
			Added Debug Print for Dynamic SQL 

			Richard W Collins	07/21/2005	Modified
			Added optional parameter to join all parent-child records by AdditionalInformation 
			
			Richard W Collins	01/20/2006	Modified
			Per TD #986 modified code in Recursion section to correctly update DTP/REF StRecordID
			
			
			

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
DECLARE	@varTableA		varchar(255)
DECLARE	@varTableB		varchar(255)
DECLARE	@varSQL			varchar(5000)
DECLARE @varJoin		varchar(1000)
DECLARE	@varSetST		varchar(100)

DECLARE	@tinyJMapperID		tinyint
DECLARE	@tinyJProductID		tinyint
DECLARE	@tinyJAdditionalInfo	tinyint
DECLARE	@tinyJLoopRepeatCount	tinyint

DECLARE	@numIsaRecordID		numeric
DECLARE	@numGsRecordID		numeric
DECLARE	@numStRecordID		numeric
DECLARE	@numParentRecordID	numeric

DECLARE	@varTempUID		varchar(50)
DECLARE	@intINSCount		int
DECLARE	@MAXINS			int


SET	@MAXINS			= 10000
SET	@intProcessFlag = 0
SET	@varTempUID		= NEWID()	--We don't need the cast because it is invalid to do so

DECLARE CsrLoop CURSOR FAST_FORWARD FOR

SELECT	L.mapLoopID
FROM   	mapLoop L
		INNER JOIN mapJobsLoop JL ON L.mapLoopID = JL.mapLoopID
WHERE	mapJobsID = @intJobsID
ORDER BY
		ProcessOrder


SET NOCOUNT ON

OPEN CsrLoop

FETCH NEXT FROM CsrLoop INTO @intLoopID

WHILE (@@fetch_status <> -1)
BEGIN
    IF (@@FETCH_STATUS <> -2)
    BEGIN
		/**************************
		Check to see if we are at 
			or greater the min 
			Loop ID

			It is done this way 
			vs. in the main cursor incase
			the loop ID's are out of
			"Process Order"
		**************************/
		IF @intLoopID = @intStartingLoop
			SET	@intProcessFlag = 1

		IF @intLoopID BETWEEN 8 AND 19
		--IF @intProcessFlag = 1
			BEGIN
				/**********************************
				Open the list of Segments for
					the specified Loop
				**********************************/
				DECLARE CsrSegment CURSOR FAST_FORWARD FOR

				SELECT	S.mapSegmentID
				FROM    mapLoopSegment S
						INNER JOIN mapJobsSegment JS ON S.mapSegmentID = JS.mapSegmentID
				WHERE   mapJobsID = @intJobsID
				AND		mapLoopID = @intLoopID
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
						IF Exists (	SELECT	*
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
								@tinyJAdditionalInfo = JoinAdditionalInformation,
								@tinyJLoopRepeatCount = JoinLoopRepeatCount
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
							SET	@varJoin = @varJoin + ' AND ISNULL(A.MapperID,''' + @varTempUID + ''') = ISNULL(B.MapperID,''' + @varTempUID + ''') '
						IF 	@tinyJProductID = 1
							SET	@varJoin = @varJoin + ' AND ISNULL(A.ProductBAFFCode,'''') = ISNULL(B.ProductBAFFCode,'''') '
						IF	@tinyJAdditionalInfo = 1
							SET	@varJoin = @varJoin + ' AND ISNULL(A.AdditionalInformation,'''') = ISNULL(B.AdditionalInformation,'''') '
						IF  @tinyJLoopRepeatCount = 1
							SET	@varJoin = @varJoin + ' AND ISNULL(A.LoopRepeatCount,'''') = ISNULL(B.LoopRepeatCount,'''') '
							
					-- New code on 7/21/2005
						IF	(@tinyJAdditionalInfo = 0 AND @intJoinAllOnAdditionalInfo = 1)
							SET	@varJoin = @varJoin + ' AND ISNULL(A.AdditionalInformation,'''') = ISNULL(B.AdditionalInformation,'''') '
							
							
						IF	@intSegmentID = 9	--This is the INS just after the ST Loop
							BEGIN
								--SET	@varSetST = ' [StRecordID] = B.[RecordID], '  --B.[ParentRecordID], '
								SET @varSQL = '
												UPDATE 	A
												SET		[ParentRecordID] = A.[STRecordID]
												FROM	' + @varTableA + ' A
												WHERE	A.mapJobsID = ' + CAST(@intJobsID as varchar) + '
												AND		A.mapSegmentID = ' + CAST(@intSegmentID as varchar) + '
												AND		A.STRecordID IS NOT NULL
												'

								IF (@intPrintSQLOnly = 1)
									PRINT (@varSQL)
								ELSE
									EXEC (@varSQL)
							END
						ELSE
							BEGIN
								SET	@varSetST = ' [StRecordID] = B.[StRecordID], '

								/*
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
								*/
								IF	(@intReCurse = 0)
									BEGIN
										SET @varSQL = '
														UPDATE 	A
														SET		[ParentRecordID] = B.[RecordID],
																[STRecordID] 	 = B.[STRecordID]
														FROM	' + @varTableA + ' A
																INNER JOIN ' + @varTableB + ' B 	ON A.mapJobsID = B.mapJobsID ' 
																									+ @varJoin + '
														WHERE	A.mapJobsID = ' + CAST(@intJobsID as varchar) + '
														AND		A.mapSegmentID = ' + CAST(@intSegmentID as varchar) + '
														AND		B.mapSegmentID = ' + CAST(@intTempSegmentID as varchar) + '
														AND		A.ParentRecordID IS NULL
														'

										IF (@intPrintSQLOnly = 1)
											PRINT (@varSQL)
										ELSE
											EXEC (@varSQL)

										/*********************************************
										If the Parent won't be sent, make sure the child is not flaged to be sent
										*********************************************/
										SET @varSQL = '
														UPDATE 	A
														SET		[IncludeInFile] = B.[IncludeInFile]
														FROM	' + @varTableA + ' A
																INNER JOIN ' + @varTableB + ' B 	ON A.mapJobsID = B.mapJobsID ' 
																									+ @varJoin + '
														WHERE	A.mapJobsID = ' + CAST(@intJobsID as varchar) + '
														AND		A.mapSegmentID = ' + CAST(@intSegmentID as varchar) + '
														AND		B.mapSegmentID = ' + CAST(@intTempSegmentID as varchar) + '
														AND		A.IncludeInFile = 1
														AND		B.IncludeInFile != 1
														'

										IF (@intPrintSQLOnly = 1)
											PRINT (@varSQL)
										ELSE
											EXEC (@varSQL)

									END
								ELSE
									BEGIN
										-- Just update the ST for a Recurse 
										-- Updated to correct invalid update to DTP/REF in Header of ST/SE loops
										-- On recursive call 1/20/2006
										SET @varSQL = '
														UPDATE 	A
														SET		[StRecordID] = B.[StRecordID]
														FROM	' + @varTableA + ' A
																INNER JOIN ' + @varTableB + ' B 	ON A.mapJobsID = B.mapJobsID
																									AND A.ParentRecordID = B.RecordID
														WHERE	A.mapJobsID = ' + CAST(@intJobsID as varchar) + '
														AND		A.mapLoopID != 3'

										IF (@intPrintSQLOnly = 1)
											PRINT (@varSQL)
										ELSE
											EXEC (@varSQL)
									END
							END
						--Print (@varSQL)
					END

					FETCH NEXT FROM CsrSegment INTO @intSegmentID
				END

				CLOSE CsrSegment

				DEALLOCATE CsrSegment
			END
    END

    FETCH NEXT FROM CsrLoop INTO @intLoopID
END

CLOSE CsrLoop

DEALLOCATE CsrLoop


IF @intReCurse = 0
	BEGIN
	
	/*****************
		Create a duplicate ST Loop if there are more than 10,000 INS Segments
	*****************/
	SELECT	@intINSCount = Count(RecordID)
	FROM	DataOut834INS
	WHERE	mapJobsID = @intJobsID
	AND		IncludeInFile = 1

	IF	@intINSCount > @MAXINS
		BEGIN
			/* Create a Temp table, and put all the INS records  into there */
			CREATE TABLE #tmpINS
			(
				RecordID 		numeric(18,0) IDENTITY (1,1) NOT NULL ,
				INSRecordID 	numeric(18,0),
				PersonsID		int,
				IsSubscriber	tinyint
			) 

			INSERT INTO #tmpINS
			(
				INSRecordID, 
				PersonsID, 
				IsSubscriber
			)
			(
				SELECT	RecordID, 
						PersonsID, 
						IsSubscriber
				FROM	DataOut834INS
				WHERE	mapJobsID 		= @intJobsID
				AND		IncludeInFile 	= 1
			)

			/*****************
				Delete the top 10,000 Records
			*****************/
			--Create a temp table of the same records
			SELECT	*
			INTO 	#tmpINS1
			FROM	#tmpINS

			--Delete the top 10,000 records
			DELETE  T1
			FROM	#tmpINS AS T1
				INNER JOIN (
						SELECT	TOP 10000 *
						FROM	#tmpINS1
						ORDER BY 
								PersonsID,
								IsSubscriber DESC
						) AS T2
					ON T2.[INSRecordID] = T1.[INSRecordID]

			--Drop the Temp table we created
			DROP TABLE #tmpINS1

		-- njohnson 8/5/2004
		-- Commenting this out because the code below never gets hit if the count
		-- is not greater than 10000 AFTER 10000 records deleted.
			-- Continue until no more record
			/* Get a count of the  records in the Temp Table */
			--SELECT	@intINSCount = Count(RecordID)
			--FROM	#tmpINS

			/* While Count > 10000 */
			WHILE (@intINSCount > @MAXINS)
				BEGIN
					/**Create a duplicate ST Loop ****/
					EXEC @numStRecordID = sp_834_InsertDuplicateSTLoop @intJobsID

					/*** Point the INS records in the Temp table to the new INS RecordID ***/
					UPDATE	DOINS
					SET		StRecordID 	= @numStRecordID,
							ParentRecordID 	= @numStRecordID
					FROM	DataOut834INS DOINS
							INNER JOIN #tmpINS T
								ON DOINS.RecordID = T.INSRecordID
					WHERE	DOINS.mapJobsID = @intJobsID

					/*****************
						Delete the top 10,000 Records
					*****************/
					--Create a temp table of the same records
					SELECT	*
					INTO 	#tmpINS2
					FROM	#tmpINS

					--Delete the top 10,000 records
					DELETE  T1
					FROM	#tmpINS AS T1
						INNER JOIN (
								SELECT	TOP 10000 *
								FROM	#tmpINS2
								ORDER BY 
										PersonsID,
										IsSubscriber DESC
								) AS T2
							ON T2.[INSRecordID] = T1.[INSRecordID]

					--Drop the Temp table we created
					DROP TABLE #tmpINS2

					/* Get a count of the  records in the Temp Table */
					SELECT	@intINSCount = Count(RecordID)
					FROM	#tmpINS
					
					-- Insert duplicate BGN, N1, etc, for any cloned ST loops that
					-- were just created...
					DECLARE @minStID int
					SELECT	@minStID = MIN(RecordID) FROM DataOut834ST
						WHERE mapJobsID = @intJobsID

					exec sp_834_InsertDuplicateBGN 		@intJobsID 	= @intJobsID, 
										@intSourceStID 	= @minStID, 
										@intCopyStID 	= @numStRecordID
					exec sp_834_InsertDuplicateTrxPolicyNum @intJobsID 	= @intJobsID, 
										@intSourceStID 	= @minStID, 
										@intCopyStID 	= @numStRecordID
					exec sp_834_InsertDuplicateFileEffDate 	@intJobsID 	= @intJobsID, 
										@intSourceStID	= @minStID, 
										@intCopyStID 	= @numStRecordID
					exec sp_834_InsertDuplicateN1Segments 	@intJobsID 	= @intJobsID, 
										@intSourceStID 	= @minStID, 
										@intCopyStID 	= @numStRecordID
				END

			/* Drop the temp Table */
			DROP TABLE #tmpINS

			/****** Update the ST ID's ***********/
			EXEC sp_834_Update_Linked_RecordID	@intEmployersID, 
								@intJobsID,
								@intStartingLoop,
								1,
								@intPrintSQLOnly
								
		
			-- njohnson 3/22/2005
			/* Move any whole families "separated" by the ST "split" to the last ST group created.
			   (By HIPAA standards, a dependent cannot appear in a trx set without his subscriber.) 
			   First, only update the INS records (the rest will get fixed below)*/
			DECLARE @maxStID int			
			SELECT	@maxStID = MAX(RecordID) FROM DataOut834ST
				WHERE mapJobsID = @intJobsID

			UPDATE	INS
			SET	ParentRecordID = @maxStID,
				StRecordID = @maxStID
			FROM	DataOut834INS INS
			WHERE	INS.SubscriberMapperID IN
				(
					-- This subquery finds "families" spanning more
					-- than one ST loop.
					select subscribermapperid
					from dataout834ins
					where mapjobsid = @intJobsID
					and includeinfile = 1
					group by subscribermapperid
					having count(distinct strecordid) > 1
				)
			AND	INS.mapJobsID = @intJobsID
			AND	INS.IncludeInFile = 1


			-- Second, update the StRecordID for all segments below INS:
			-- This will also correct any incorrect StRecordIDs from the
			-- recursed call.
			declare @tablename varchar(255),
				@sql1 varchar(8000)
			
			DECLARE csr CURSOR FAST_FORWARD FOR  
			SELECT distinct T.TableName
			FROM    mapJobsSegment JS   
			  INNER JOIN mapSegment S  
			   ON JS.mapSegmentID = S.mapSegmentID  
			  INNER JOIN mapTables T  
			   ON S.mapTablesID = T.mapTablesID  
			WHERE   mapJobsID = @intJobsID  
			AND  JS.ActiveSegment = 1  
			AND  S.mapSegmentID NOT IN (9,62,64,1,2,3,4,5,6,7,8,61,65,63)  -- not any of the "headers, "trailers", or the INS segment.
			                           
			open csr
			fetch next from csr into  @tablename
			
			while @@fetch_status=0
			begin
				set @sql1 = 'update 	DO
						set 	StRecordID = INS.StRecordID
						from 	DataOut834INS INS
						join 	'+ @tablename + ' DO
							on INS.mapJobsID = DO.mapJobsID
							and INS.MapperID = DO.MapperID
						where 	INS.mapJobsID = ' + cast(@intJobsID as varchar) + ' 
						and 	INS.StRecordID != DO.StRecordID
						and 	DO.IncludeInFile = 1'
				--print @sql1
				exec (@sql1)
				fetch next from csr into  @tablename
			end
			close csr
			deallocate csr

			-- Update the GE segment to reflect the correct number of ST loops.
			DECLARE @intSTCount   int  
			SELECT @intSTCount = COUNT(*)  
			FROM DataOut834ST  
			WHERE mapJobsID = @intJobsID  
			AND  IncludeInFile = 1  
			
			UPDATE 	DataOut834GE
			SET	GE01_Number_Of_TS_Included = @intSTCount
			WHERE	mapJobsID = @intJobsID
			AND	IncludeInFile = 1
			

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
