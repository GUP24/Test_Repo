
CREATE PROCEDURE stage.sp_br_DataIO_834_ExcludeElectionsPastXDays
						(
							@intClientID 				int,
							@intJobID 					int,
							@intSystemID				int,
							@intDirectionFlag			int,
							@intJobRunLogID				int,
							@intRegValue	 			int
						)

AS


/******************************************************************
Purpose :	This procedure will exclude elections with a CoverageBeginDate that is past X days in the future

Inputs  :   mapClientID
			mapJobID
			mapSystemID
			mapDirectionFlag
			registry key value
		
Returns :   None

Authors	:	Bobby Viall			11/10/2010

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(2000)
DECLARE	@varSPName			varchar(100)

DECLARE @varLogMsg			varchar(500)

DECLARE	@dteConsolidate		datetime
DECLARE	@intCount			int
DECLARE	@intPosition		int
DECLARE	@dteNewCBDDate		datetime
DECLARE	@dteOldCBDDate		datetime
DECLARE	@dteNewCCDDate		datetime
DECLARE	@dteOldCCDDate		datetime
DECLARE	@MemberID			varchar(50)
DECLARE	@IsSubscriber		int
DECLARE	@ProductBAFFCode	varchar(50)


SET @varSPName = 'sp_br_DataIO_834_ExcludeElectionsPastXDays'

SET		@dteConsolidate	= DATEADD(d, CAST(@intRegValue as int), GetDate())
		
-- Error coverages past @dteConsolidate
SET @varLogMsg = 'DataIO_834_ExcludeElectionsPastXDays: Error coverages past @dteConsolidate'

UPDATE	DataIO834DTP
SET		IncludeInFile				= 66
WHERE	mapJobID					= @intJobID
	AND	mapDirectionFlag			= 0
	AND	IncludeInFile				= 1
	AND	DTP01_Date_Time_Qualifier	= '348'
	AND	CAST(DTP03_Date_Time_Period as datetime) > @dteConsolidate

UPDATE	h
SET		h.IncludeInFile			= 66
FROM	DataIO834HD h
INNER JOIN DataIO834DTP d
	ON	h.mapJobID				= d.mapJobID
	AND h.MemberID				= d.MemberID
	AND h.RecordID				= d.ParentRecordID
WHERE	d.mapJobID				= @intJobID
	AND	d.IncludeInFile			= 66
									
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END


-- If two active records exist then error earlier one
SET @varLogMsg = 'DataIO_834_ExcludeElectionsPastXDays: If two active records exist then error earlier one'

CREATE TABLE	#tmpDTP (RecordID int IDENTITY (1,1), MemberID varchar(50), IsSubscriber int, ProductBAFFCode varchar(50), 
						OptionBAFFCode varchar(50), DTP03_Date_Time_Period varchar(35))

INSERT INTO #tmpDTP (MemberID, IsSubscriber, ProductBAFFCode, OptionBAFFCode, DTP03_Date_Time_Period)
	SELECT	MemberID, IsSubscriber, ProductBAFFCode, OptionBAFFCode, DTP03_Date_Time_Period
	FROM	DataIO834DTP
	WHERE	mapJobID					= @intJobID
		AND	mapDirectionFlag			= 0
		AND	IncludeInFile				= 1
		AND	DTP01_Date_Time_Qualifier	= '348'
	ORDER BY MemberID, IsSubscriber, ProductBAFFCode, OptionBAFFCode, DTP03_Date_Time_Period

SELECT	@intPosition = 1, @intCount = count(*) FROM #tmpDTP

WHILE (@intPosition <= @intCount)
	BEGIN
		IF @MemberID IN (SELECT MemberID FROM #tmpDTP WHERE RecordID = @intPosition)
			BEGIN
				IF @ProductBAFFCode IN (SELECT ProductBAFFCode FROM #tmpDTP WHERE RecordID = @intPosition)
					BEGIN
						SELECT	@dteNewCBDDate		= DTP03_Date_Time_Period
						FROM	#tmpDTP
						WHERE	RecordID		= @intPosition
						
						IF @dteOldCBDDate = @dteNewCBDDate
							BEGIN
								IF @dteOldCBDDate > @dteNewCBDDate
									BEGIN
										SET @varLogMsg = 'DataIO_834_ExcludeElectionsPastXDays: Error older record - CCD - new date'

										UPDATE	DataIO834DTP
										SET		IncludeInFile				= 67
										WHERE	mapJobID					= @intJobID
											AND	mapDirectionFlag			= 0
											AND	IncludeInFile				= 1
											AND MemberID					= @MemberID
											AND ProductBAFFCode				= @ProductBAFFCode
											AND	DTP01_Date_Time_Qualifier	= '348'
											AND	DTP03_Date_Time_Period		= @dteNewCBDDate
											
										IF @@ERROR != 0 
											BEGIN
												SET		@intError = 1
												GOTO 	ERRORHANDLER
											END
									END
								ELSE
									BEGIN
										SET @varLogMsg = 'DataIO_834_ExcludeElectionsPastXDays: Error older record - CCD - old date'

										UPDATE	DataIO834DTP
										SET		IncludeInFile				= 67
										WHERE	mapJobID					= @intJobID
											AND	mapDirectionFlag			= 0
											AND	IncludeInFile				= 1
											AND	DTP01_Date_Time_Qualifier	= '348'
											AND	DTP03_Date_Time_Period		= @dteOldCBDDate
											
										IF @@ERROR != 0 
											BEGIN
												SET		@intError = 1
												GOTO 	ERRORHANDLER
											END
									END
							
							END
						ELSE
							BEGIN						
								IF @dteOldCBDDate > @dteNewCBDDate
									BEGIN
										SET @varLogMsg = 'DataIO_834_ExcludeElectionsPastXDays: Error older record - CBD - new date'

										UPDATE	DataIO834DTP
										SET		IncludeInFile				= 67
										WHERE	mapJobID					= @intJobID
											AND	mapDirectionFlag			= 0
											AND	IncludeInFile				= 1
											AND MemberID					= @MemberID
											AND ProductBAFFCode				= @ProductBAFFCode
											AND	DTP01_Date_Time_Qualifier	= '348'
											AND	DTP03_Date_Time_Period		= @dteNewCBDDate
											
										IF @@ERROR != 0 
											BEGIN
												SET		@intError = 1
												GOTO 	ERRORHANDLER
											END
									END
								ELSE
									BEGIN
										SET @varLogMsg = 'DataIO_834_ExcludeElectionsPastXDays: Error older record - CBD - old date'

										UPDATE	DataIO834DTP
										SET		IncludeInFile				= 67
										WHERE	mapJobID					= @intJobID
											AND	mapDirectionFlag			= 0
											AND	IncludeInFile				= 1
											AND	DTP01_Date_Time_Qualifier	= '348'
											AND	DTP03_Date_Time_Period		= @dteOldCBDDate
											
										IF @@ERROR != 0 
											BEGIN
												SET		@intError = 1
												GOTO 	ERRORHANDLER
											END
									END
								END
								
						UPDATE	h
						SET		h.IncludeInFile			= 67
						FROM	DataIO834HD h
						INNER JOIN DataIO834DTP d
							ON	h.mapJobID				= d.mapJobID
							AND h.MemberID				= d.MemberID
							AND h.RecordID				= d.ParentRecordID
						WHERE	d.mapJobID				= @intJobID
							AND	d.IncludeInFile			= 67
									
						IF @@ERROR != 0 
							BEGIN
								SET		@intError = 1
								GOTO 	ERRORHANDLER
							END
					END
				ELSE
					BEGIN
						SELECT	@ProductBAFFCode		= ProductBAFFCode,
								@dteNewCBDDate				= DTP03_Date_Time_Period
						FROM	#tmpDTP
						WHERE	RecordID				= @intPosition
					END
			END
		ELSE
			BEGIN
				SELECT	@MemberID				= MemberID, 
						@IsSubscriber			= IsSubscriber, 
						@ProductBAFFCode		= ProductBAFFCode,
						@dteNewCBDDate				= DTP03_Date_Time_Period
				FROM	#tmpDTP
				WHERE	RecordID				= @intPosition
			END

		SET	@dteOldCBDDate		= @dteNewCBDDate	
		SET	@intPosition	= @intPosition + 1
	END

DROP TABLE #tmpDTP

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END


RETURN



ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO



EXEC	dba.StageToDBO

GO