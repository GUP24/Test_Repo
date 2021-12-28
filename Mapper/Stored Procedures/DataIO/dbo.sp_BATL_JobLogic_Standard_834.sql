create procedure stage.sp_BATL_JobLogic_Standard_834
        (  
		        @intClientID		as int,   
		        @intJobID			as int,  
		        @intSystemID		as int,
		        @intJobRunLogID		as int,  
		        @intTestMode		as int,  
		        @intAuditMode		as int,  
		        @intTrackChanges	as int  
        )  


AS


/******************************************************************
Purpose :	This Proc will run standard job logic for a BATL 834 job

Inputs  :   mapClientID
			mapJobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Bobby Viall			11/11/2010			

History	:	Bobby Viall			03/24/2011
				Changed direct database updates to temp table updates
				Added logic for PendingCoverageFlag
			Bobby Viall			09/08/2011 
				Moved Registry Key logic to sp_BATL_CoreLogic

Notes	:		

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(2000)
DECLARE	@varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

DECLARE	@vcRegValue			varchar(255)
DECLARE	@intJobTypeID		int
DECLARE @varParamList		varchar(200)

DECLARE	@intCount			int
DECLARE	@intPosition		int
DECLARE	@dteNewCBDDate		datetime
DECLARE	@dteOldCBDDate		datetime
DECLARE	@dteNewCCDDate		datetime
DECLARE	@dteOldCCDDate		datetime
DECLARE	@MemberID			varchar(50)
DECLARE	@BenefitID			varchar(50)


SET @varSPName = 'sp_BATL_JobLogic_Standard_834'


/*************************************************************************
	Registry Key: DataIO_ExcludeElectionsPastXDays
*************************************************************************/
--DECLARE	@dteExclude	datetime

--EXEC	sp_mapGetDBRegValue @intClientID, 
--							@intJobID, 
--							'DataIO_ExcludeElectionsPastXDays',
--							@vcRegValue OUTPUT
							
--IF(@vcRegValue IS NOT NULL)
--	BEGIN
--		SET		@dteExclude	= DATEADD(d, CAST(@vcRegValue as int), GetDate())
				
--		-- Error coverages past @dteExclude
--		SET @varLogMsg = 'DataIO_ExcludeElectionsPastXDays: Error coverages past @dteExclude'

--		UPDATE	DataIOMemberCoverage
--		SET		mapErrorCode			= 66
--		WHERE	mapJobID				= @intJobID
--			AND	mapDirectionFlag		= 0
--			AND	mapErrorCode			IS NULL
--			AND	(	CoverageBeginDate		> @dteExclude
--				OR	CoverageChangeDate		> @dteExclude	)
											
--		IF @@ERROR != 0 
--			BEGIN
--				SET		@intError = 1
--				GOTO 	ERRORHANDLER
--			END

--		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
--	END
/*************************************************************************
	End of Registry Key: DataIO_ExcludeElectionsPastXDays
*************************************************************************/


-- If two active records exist then error earlier one for PendingCoverageFlag = 0
--SET @varLogMsg = 'If two active records exist then error earlier one for PendingCoverageFlag = 0'

--CREATE TABLE	#tmpMC0 (MemberID varchar(50), BenefitID varchar(50), mapJobID int, mapDirectionFlag int, 
--						PendingCoverageFlag int, mapErrorCode int, RecordQty int)

--INSERT INTO #tmpMC0 (MemberID, BenefitID, mapJobID, mapDirectionFlag, PendingCoverageFlag, mapErrorCode, RecordQty)
--	SELECT	MemberID, BenefitID, mapJobID, mapDirectionFlag, PendingCoverageFlag, mapErrorCode, count(*)
--	FROM	DataIOMemberCoverage
--	GROUP BY	MemberID, BenefitID, mapJobID, mapDirectionFlag, PendingCoverageFlag, mapErrorCode
--	HAVING	mapJobID					= @intJobID
--		AND	mapDirectionFlag			= 0
--		AND	PendingCoverageFlag			= 0
--		AND	mapErrorCode				IS NULL
--		AND	count(*)					> 1

--CREATE TABLE	#tmpDTP0 (RecordID int IDENTITY (1,1), MemberID varchar(50), BenefitID varchar(50), mapErrorCode int, 
--						CoverageBeginDate smalldatetime, CoverageChangeDate smalldatetime,  
--						MatchingBeginDate smalldatetime, MatchingChangeDate smalldatetime)

--INSERT INTO #tmpDTP0 (MemberID, BenefitID, CoverageBeginDate, CoverageChangeDate)
--	SELECT	mc.MemberID, mc.BenefitID, IsNull(mc.CoverageBeginDate,''), IsNull(mc.CoverageChangeDate,'')
--	FROM	DataIOMemberCoverage mc
--	INNER JOIN #tmpMC0 tmp
--		ON	tmp.mapJobID				= mc.mapJobID
--		AND	tmp.MemberID				= mc.MemberID
--		AND	tmp.BenefitID				= mc.BenefitID
--		AND	tmp.mapDirectionFlag		= mc.mapDirectionFlag
--		AND	tmp.PendingCoverageFlag		= mc.PendingCoverageFlag
--	WHERE	mc.mapJobID					= @intJobID
--		AND	mc.mapDirectionFlag			= 0
--		AND	mc.PendingCoverageFlag		= 0
--		AND	mc.mapErrorCode				IS NULL
--	ORDER BY MemberID, BenefitID, CoverageBeginDate, CoverageChangeDate

--SELECT	@intPosition = 1, @intCount = count(*) FROM #tmpDTP0

--WHILE (@intPosition <= @intCount)
--	BEGIN
--		IF @MemberID IN (SELECT MemberID FROM #tmpDTP0 WHERE RecordID = @intPosition)
--			BEGIN
--				IF @BenefitID IN (SELECT BenefitID FROM #tmpDTP0 WHERE RecordID = @intPosition)
--					BEGIN
--						SELECT	@dteNewCBDDate	= CoverageBeginDate,
--								@dteNewCCDDate	= CoverageChangeDate
--						FROM	#tmpDTP0
--						WHERE	RecordID		= @intPosition
						
--						IF @dteOldCBDDate = @dteNewCBDDate
--							BEGIN
--								IF @dteOldCCDDate > @dteNewCCDDate
--									BEGIN
--										SET @varLogMsg = 'Error older record - CCD - new date'

--										UPDATE	#tmpDTP0
--										SET		mapErrorCode		= 67,
--												MatchingBeginDate	= @dteNewCBDDate,
--												MatchingChangeDate	= @dteNewCCDDate
--										WHERE	mapErrorCode		IS NULL
--											AND MemberID			= @MemberID
--											AND BenefitID			= @BenefitID
--											AND	CoverageChangeDate	= @dteNewCCDDate
--									END
--								ELSE
--									BEGIN
--										SET @varLogMsg = 'Error older record - CCD - old date'

--										UPDATE	#tmpDTP0
--										SET		mapErrorCode		= 67,
--												MatchingBeginDate	= @dteOldCBDDate,
--												MatchingChangeDate	= @dteOldCCDDate
--										WHERE	mapErrorCode		IS NULL
--											AND MemberID			= @MemberID
--											AND BenefitID			= @BenefitID
--											AND	CoverageChangeDate	= @dteOldCCDDate
--									END
							
--							END
--						ELSE
--							BEGIN						
--								IF @dteOldCBDDate > @dteNewCBDDate
--									BEGIN
--										SET @varLogMsg = 'Error older record - CBD - new date'

--										UPDATE	#tmpDTP0
--										SET		mapErrorCode		= 67,
--												MatchingBeginDate	= @dteNewCBDDate,
--												MatchingChangeDate	= @dteNewCCDDate
--										WHERE	mapErrorCode		IS NULL
--											AND MemberID			= @MemberID
--											AND BenefitID			= @BenefitID
--											AND	CoverageBeginDate	= @dteNewCBDDate
--									END
--								ELSE
--									BEGIN
--										SET @varLogMsg = 'Error older record - CBD - old date'

--										UPDATE	#tmpDTP0
--										SET		mapErrorCode		= 67,
--												MatchingBeginDate	= @dteOldCBDDate,
--												MatchingChangeDate	= @dteOldCCDDate
--										WHERE	mapErrorCode		IS NULL
--											AND MemberID			= @MemberID
--											AND BenefitID			= @BenefitID
--											AND	CoverageBeginDate	= @dteOldCBDDate
--									END
--								END
--					END
--				ELSE
--					BEGIN
--						SELECT	@BenefitID				= BenefitID,
--								@dteNewCBDDate			= CoverageBeginDate,
--								@dteNewCCDDate			= CoverageChangeDate
--						FROM	#tmpDTP0
--						WHERE	RecordID				= @intPosition
--					END
--			END
--		ELSE
--			BEGIN
--				SELECT	@MemberID				= MemberID, 
--						@BenefitID				= BenefitID,
--						@dteNewCBDDate			= CoverageBeginDate,
--						@dteNewCCDDate			= CoverageChangeDate
--				FROM	#tmpDTP0
--				WHERE	RecordID				= @intPosition
--			END

--		SET	@dteOldCBDDate	= @dteNewCBDDate
--		SET	@dteOldCCDDate	= @dteNewCCDDate	
--		SET	@intPosition	= @intPosition + 1
--	END

--SET @varLogMsg = 'Update DataIOMemberCoverage: PendingCoverageFlag = 0'

--UPDATE	dmc
--SET		dmc.mapErrorCode		= 67
--FROM	DataIOMemberCoverage dmc
--INNER JOIN #tmpDTP0 tmp
--	ON	dmc.MemberID			= tmp.MemberID
--	AND dmc.BenefitID			= tmp.BenefitID
--	AND	dmc.CoverageBeginDate	= tmp.MatchingBeginDate
--	AND	dmc.CoverageChangeDate	= tmp.MatchingChangeDate
--	AND	dmc.PendingCoverageFlag	= 0
--	AND	tmp.mapErrorCode		= 67
--WHERE	dmc.mapJobID			= @intJobID
--	AND	dmc.mapDirectionFlag	= 0
--	AND	dmc.mapErrorCode		IS NULL
	
--DROP TABLE #tmpDTP0
--DROP TABLE #tmpMC0
											
--IF @@ERROR != 0 
--	BEGIN
--		SET		@intError = 1
--		GOTO 	ERRORHANDLER
--	END
  
--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 


---- If two active records exist then error earlier one for PendingCoverageFlag = 1
--SET @varLogMsg = 'If two active records exist then error earlier one for PendingCoverageFlag = 1'

--CREATE TABLE	#tmpMC1 (MemberID varchar(50), BenefitID varchar(50), mapJobID int, mapDirectionFlag int, 
--						PendingCoverageFlag int, mapErrorCode int, RecordQty int)

--INSERT INTO #tmpMC1 (MemberID, BenefitID, mapJobID, mapDirectionFlag, PendingCoverageFlag, mapErrorCode, RecordQty)
--	SELECT	MemberID, BenefitID, mapJobID, mapDirectionFlag, PendingCoverageFlag, mapErrorCode, count(*)
--	FROM	DataIOMemberCoverage
--	GROUP BY	MemberID, BenefitID, mapJobID, mapDirectionFlag, PendingCoverageFlag, mapErrorCode
--	HAVING	mapJobID					= @intJobID
--		AND	mapDirectionFlag			= 0
--		AND	PendingCoverageFlag			= 1
--		AND	mapErrorCode				IS NULL
--		AND	count(*)					> 1

--CREATE TABLE	#tmpDTP1 (RecordID int IDENTITY (1,1), MemberID varchar(50), BenefitID varchar(50), mapErrorCode int, 
--						CoverageBeginDate smalldatetime, CoverageChangeDate smalldatetime,  
--						MatchingBeginDate smalldatetime, MatchingChangeDate smalldatetime)

--INSERT INTO #tmpDTP1 (MemberID, BenefitID, CoverageBeginDate, CoverageChangeDate)
--	SELECT	mc.MemberID, mc.BenefitID, IsNull(mc.CoverageBeginDate,''), IsNull(mc.CoverageChangeDate,'')
--	FROM	DataIOMemberCoverage mc
--	INNER JOIN #tmpMC1 tmp
--		ON	tmp.mapJobID				= mc.mapJobID
--		AND	tmp.MemberID				= mc.MemberID
--		AND	tmp.BenefitID				= mc.BenefitID
--		AND	tmp.mapDirectionFlag		= mc.mapDirectionFlag
--		AND	tmp.PendingCoverageFlag		= mc.PendingCoverageFlag
--	WHERE	mc.mapJobID					= @intJobID
--		AND	mc.mapDirectionFlag			= 0
--		AND	mc.PendingCoverageFlag		= 1
--		AND	mc.mapErrorCode				IS NULL
--	ORDER BY MemberID, BenefitID, CoverageBeginDate, CoverageChangeDate

--SELECT	@intPosition = 1, @intCount = count(*) FROM #tmpDTP1

--WHILE (@intPosition <= @intCount)
--	BEGIN
--		IF @MemberID IN (SELECT MemberID FROM #tmpDTP1 WHERE RecordID = @intPosition)
--			BEGIN
--				IF @BenefitID IN (SELECT BenefitID FROM #tmpDTP1 WHERE RecordID = @intPosition)
--					BEGIN
--						SELECT	@dteNewCBDDate	= CoverageBeginDate,
--								@dteNewCCDDate	= CoverageChangeDate
--						FROM	#tmpDTP1
--						WHERE	RecordID		= @intPosition
						
--						IF @dteOldCBDDate = @dteNewCBDDate
--							BEGIN
--								IF @dteOldCCDDate > @dteNewCCDDate
--									BEGIN
--										SET @varLogMsg = 'Error older record - CCD - new date'

--										UPDATE	#tmpDTP1
--										SET		mapErrorCode		= 67,
--												MatchingBeginDate	= @dteNewCBDDate,
--												MatchingChangeDate	= @dteNewCCDDate
--										WHERE	mapErrorCode		IS NULL
--											AND MemberID			= @MemberID
--											AND BenefitID			= @BenefitID
--											AND	CoverageChangeDate	= @dteNewCCDDate
--									END
--								ELSE
--									BEGIN
--										SET @varLogMsg = 'Error older record - CCD - old date'

--										UPDATE	#tmpDTP1
--										SET		mapErrorCode		= 67,
--												MatchingBeginDate	= @dteOldCBDDate,
--												MatchingChangeDate	= @dteOldCCDDate
--										WHERE	mapErrorCode		IS NULL
--											AND MemberID			= @MemberID
--											AND BenefitID			= @BenefitID
--											AND	CoverageChangeDate	= @dteOldCCDDate
--									END
							
--							END
--						ELSE
--							BEGIN						
--								IF @dteOldCBDDate > @dteNewCBDDate
--									BEGIN
--										SET @varLogMsg = 'Error older record - CBD - new date'

--										UPDATE	#tmpDTP1
--										SET		mapErrorCode		= 67,
--												MatchingBeginDate	= @dteNewCBDDate,
--												MatchingChangeDate	= @dteNewCCDDate
--										WHERE	mapErrorCode		IS NULL
--											AND MemberID			= @MemberID
--											AND BenefitID			= @BenefitID
--											AND	CoverageBeginDate	= @dteNewCBDDate
--									END
--								ELSE
--									BEGIN
--										SET @varLogMsg = 'Error older record - CBD - old date'

--										UPDATE	#tmpDTP1
--										SET		mapErrorCode		= 67,
--												MatchingBeginDate	= @dteOldCBDDate,
--												MatchingChangeDate	= @dteOldCCDDate
--										WHERE	mapErrorCode		IS NULL
--											AND MemberID			= @MemberID
--											AND BenefitID			= @BenefitID
--											AND	CoverageBeginDate	= @dteOldCBDDate
--									END
--								END
--					END
--				ELSE
--					BEGIN
--						SELECT	@BenefitID				= BenefitID,
--								@dteNewCBDDate			= CoverageBeginDate,
--								@dteNewCCDDate			= CoverageChangeDate
--						FROM	#tmpDTP1
--						WHERE	RecordID				= @intPosition
--					END
--			END
--		ELSE
--			BEGIN
--				SELECT	@MemberID				= MemberID, 
--						@BenefitID				= BenefitID,
--						@dteNewCBDDate			= CoverageBeginDate,
--						@dteNewCCDDate			= CoverageChangeDate
--				FROM	#tmpDTP1
--				WHERE	RecordID				= @intPosition
--			END

--		SET	@dteOldCBDDate	= @dteNewCBDDate
--		SET	@dteOldCCDDate	= @dteNewCCDDate	
--		SET	@intPosition	= @intPosition + 1
--	END

--SET @varLogMsg = 'Update DataIOMemberCoverage: PendingCoverageFlag = 1'

--UPDATE	dmc
--SET		dmc.mapErrorCode		= 67
--FROM	DataIOMemberCoverage dmc
--INNER JOIN #tmpDTP1 tmp
--	ON	dmc.MemberID			= tmp.MemberID
--	AND dmc.BenefitID			= tmp.BenefitID
--	AND	dmc.CoverageBeginDate	= tmp.MatchingBeginDate
--	AND	dmc.CoverageChangeDate	= tmp.MatchingChangeDate
--	AND	dmc.PendingCoverageFlag	= 1
--	AND	tmp.mapErrorCode		= 67
--WHERE	dmc.mapJobID			= @intJobID
--	AND	dmc.mapDirectionFlag	= 0
--	AND	dmc.mapErrorCode		IS NULL
	
--DROP TABLE #tmpDTP1
--DROP TABLE #tmpMC1
											
--IF @@ERROR != 0 
--	BEGIN
--		SET		@intError = 1
--		GOTO 	ERRORHANDLER
--	END
  
--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


---- If two active records exist then error earlier one for PendingCoverageFlag = 2
--SET @varLogMsg = 'If two active records exist then error earlier one for PendingCoverageFlag = 2'

--CREATE TABLE	#tmpMC2 (MemberID varchar(50), BenefitID varchar(50), mapJobID int, mapDirectionFlag int, 
--						PendingCoverageFlag int, mapErrorCode int, RecordQty int)

--INSERT INTO #tmpMC2 (MemberID, BenefitID, mapJobID, mapDirectionFlag, PendingCoverageFlag, mapErrorCode, RecordQty)
--	SELECT	MemberID, BenefitID, mapJobID, mapDirectionFlag, PendingCoverageFlag, mapErrorCode, count(*)
--	FROM	DataIOMemberCoverage
--	GROUP BY	MemberID, BenefitID, mapJobID, mapDirectionFlag, PendingCoverageFlag, mapErrorCode
--	HAVING	mapJobID					= @intJobID
--		AND	mapDirectionFlag			= 0
--		AND	PendingCoverageFlag			= 2
--		AND	mapErrorCode				IS NULL
--		AND	count(*)					> 1

--CREATE TABLE	#tmpDTP2 (RecordID int IDENTITY (1,1), MemberID varchar(50), BenefitID varchar(50), mapErrorCode int, 
--						CoverageBeginDate smalldatetime, CoverageChangeDate smalldatetime,  
--						MatchingBeginDate smalldatetime, MatchingChangeDate smalldatetime)

--INSERT INTO #tmpDTP2 (MemberID, BenefitID, CoverageBeginDate, CoverageChangeDate)
--	SELECT	mc.MemberID, mc.BenefitID, IsNull(mc.CoverageBeginDate,''), IsNull(mc.CoverageChangeDate,'')
--	FROM	DataIOMemberCoverage mc
--	INNER JOIN #tmpMC2 tmp
--		ON	tmp.mapJobID				= mc.mapJobID
--		AND	tmp.MemberID				= mc.MemberID
--		AND	tmp.BenefitID				= mc.BenefitID
--		AND	tmp.mapDirectionFlag		= mc.mapDirectionFlag
--		AND	tmp.PendingCoverageFlag		= mc.PendingCoverageFlag
--	WHERE	mc.mapJobID					= @intJobID
--		AND	mc.mapDirectionFlag			= 0
--		AND	mc.PendingCoverageFlag		= 2
--		AND	mc.mapErrorCode				IS NULL
--	ORDER BY MemberID, BenefitID, CoverageBeginDate, CoverageChangeDate

--SELECT	@intPosition = 1, @intCount = count(*) FROM #tmpDTP2

--WHILE (@intPosition <= @intCount)
--	BEGIN
--		IF @MemberID IN (SELECT MemberID FROM #tmpDTP2 WHERE RecordID = @intPosition)
--			BEGIN
--				IF @BenefitID IN (SELECT BenefitID FROM #tmpDTP2 WHERE RecordID = @intPosition)
--					BEGIN
--						SELECT	@dteNewCBDDate	= CoverageBeginDate,
--								@dteNewCCDDate	= CoverageChangeDate
--						FROM	#tmpDTP2
--						WHERE	RecordID		= @intPosition
						
--						IF @dteOldCBDDate = @dteNewCBDDate
--							BEGIN
--								IF @dteOldCCDDate > @dteNewCCDDate
--									BEGIN
--										SET @varLogMsg = 'Error older record - CCD - new date'

--										UPDATE	#tmpDTP2
--										SET		mapErrorCode		= 67,
--												MatchingBeginDate	= @dteNewCBDDate,
--												MatchingChangeDate	= @dteNewCCDDate
--										WHERE	mapErrorCode		IS NULL
--											AND MemberID			= @MemberID
--											AND BenefitID			= @BenefitID
--											AND	CoverageChangeDate	= @dteNewCCDDate
--									END
--								ELSE
--									BEGIN
--										SET @varLogMsg = 'Error older record - CCD - old date'

--										UPDATE	#tmpDTP2
--										SET		mapErrorCode		= 67,
--												MatchingBeginDate	= @dteOldCBDDate,
--												MatchingChangeDate	= @dteOldCCDDate
--										WHERE	mapErrorCode		IS NULL
--											AND MemberID			= @MemberID
--											AND BenefitID			= @BenefitID
--											AND	CoverageChangeDate	= @dteOldCCDDate
--									END
							
--							END
--						ELSE
--							BEGIN						
--								IF @dteOldCBDDate > @dteNewCBDDate
--									BEGIN
--										SET @varLogMsg = 'Error older record - CBD - new date'

--										UPDATE	#tmpDTP2
--										SET		mapErrorCode		= 67,
--												MatchingBeginDate	= @dteNewCBDDate,
--												MatchingChangeDate	= @dteNewCCDDate
--										WHERE	mapErrorCode		IS NULL
--											AND MemberID			= @MemberID
--											AND BenefitID			= @BenefitID
--											AND	CoverageBeginDate	= @dteNewCBDDate
--									END
--								ELSE
--									BEGIN
--										SET @varLogMsg = 'Error older record - CBD - old date'

--										UPDATE	#tmpDTP2
--										SET		mapErrorCode		= 67,
--												MatchingBeginDate	= @dteOldCBDDate,
--												MatchingChangeDate	= @dteOldCCDDate
--										WHERE	mapErrorCode		IS NULL
--											AND MemberID			= @MemberID
--											AND BenefitID			= @BenefitID
--											AND	CoverageBeginDate	= @dteOldCBDDate
--									END
--								END
--					END
--				ELSE
--					BEGIN
--						SELECT	@BenefitID				= BenefitID,
--								@dteNewCBDDate			= CoverageBeginDate,
--								@dteNewCCDDate			= CoverageChangeDate
--						FROM	#tmpDTP2
--						WHERE	RecordID				= @intPosition
--					END
--			END
--		ELSE
--			BEGIN
--				SELECT	@MemberID				= MemberID, 
--						@BenefitID				= BenefitID,
--						@dteNewCBDDate			= CoverageBeginDate,
--						@dteNewCCDDate			= CoverageChangeDate
--				FROM	#tmpDTP2
--				WHERE	RecordID				= @intPosition
--			END

--		SET	@dteOldCBDDate	= @dteNewCBDDate
--		SET	@dteOldCCDDate	= @dteNewCCDDate	
--		SET	@intPosition	= @intPosition + 1
--	END

--SET @varLogMsg = 'Update DataIOMemberCoverage: PendingCoverageFlag = 2'

--UPDATE	dmc
--SET		dmc.mapErrorCode		= 67
--FROM	DataIOMemberCoverage dmc
--INNER JOIN #tmpDTP2 tmp
--	ON	dmc.MemberID			= tmp.MemberID
--	AND dmc.BenefitID			= tmp.BenefitID
--	AND	dmc.CoverageBeginDate	= tmp.MatchingBeginDate
--	AND	dmc.CoverageChangeDate	= tmp.MatchingChangeDate
--	AND	dmc.PendingCoverageFlag	= 2
--	AND	tmp.mapErrorCode		= 67
--WHERE	dmc.mapJobID			= @intJobID
--	AND	dmc.mapDirectionFlag	= 0
--	AND	dmc.mapErrorCode		IS NULL
	
--DROP TABLE #tmpDTP2
--DROP TABLE #tmpMC2
											
--IF @@ERROR != 0 
--	BEGIN
--		SET		@intError = 1
--		GOTO 	ERRORHANDLER
--	END
  
--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 



RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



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

go
dba.stagetodbo
go
