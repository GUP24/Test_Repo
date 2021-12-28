CREATE PROCEDURE stage.sp_TrackChanges_834_DataIO_Loop_2000
								(
								@intClientID		as int,
								@intJobID 			as int,
								@intJobRunLogID		as int,
								@intTestMode 		as int
								)


AS


/******************************************************************
Purpose :	This procedure will perform track changes for Loop 2000 from current data & archived data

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

DECLARE @varStoredProc	varchar(200)
DECLARE @varLogMsg		varchar(500)

DECLARE	@intSegmentID	int

SET @varStoredProc = 'sp_TrackChanges_834_DataIO_NoInclude'


-- INS Segment (209) - Member Level Detail
SET @varLogMsg = 'INS Segment (209) - Member Level Detail'

SET	@intSegmentID = 209
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment	@intClientID 		= @intClientID,
														@intJobID 			= @intJobID,
														@intJobRunLogID		= @intJobRunLogID,
														@intSegmentID 		= @intSegmentID, 
														@vcAdditionalClause	= '',
														@intDetectChange	= 2,
														@intAddBackTerm 	= 2, 
														@intAddBackChange 	= 0
												
EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements	@intJobID, 
															@intSourceSegmentID		= @intSegmentID, 
															@intRequiredSegmentID	= DEFAULT

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
															

-- REF Segment (210) - Subscriber Number
SET @varLogMsg = 'REF Segment (210) - Subscriber Number'

SET	@intSegmentID = 210
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment	@intClientID 		= @intClientID,
														@intJobID 			= @intJobID,
														@intJobRunLogID		= @intJobRunLogID, 
														@intSegmentID 		= @intSegmentID, 
														@vcAdditionalClause	= '', 
														@intDetectChange	= 2,
														@intAddBackTerm 	= 2, 
														@intAddBackChange 	= 0

EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements	@intJobID, 
															@intSourceSegmentID		= @intSegmentID, 
															@intRequiredSegmentID	= DEFAULT

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
															

-- REF Segment (211) - Member Policy Number
SET @varLogMsg = 'REF Segment (211) - Member Policy Number'

SET	@intSegmentID = 211
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment	@intClientID 		= @intClientID,
														@intJobID 			= @intJobID, 
														@intJobRunLogID		= @intJobRunLogID,
														@intSegmentID 		= @intSegmentID, 
														@vcAdditionalClause	= '', 
														@intDetectChange	= 2,
														@intAddBackTerm 	= 2, 
														@intAddBackChange 	= 0

EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements	@intJobID, 
															@intSourceSegmentID		= @intSegmentID, 
															@intRequiredSegmentID	= DEFAULT

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
							

-- REF Segment (212) - Member Identification Number
SET @varLogMsg = 'REF Segment (212) - Member Identification Number'

SET	@intSegmentID = 212
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment	@intClientID 		= @intClientID,
														@intJobID 			= @intJobID,
														@intJobRunLogID		= @intJobRunLogID, 
														@intSegmentID 		= @intSegmentID, 
														@vcAdditionalClause	= '', 
														@intDetectChange	= 2,
														@intAddBackTerm 	= 2, 
														@intAddBackChange 	= 0

EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements	@intJobID, 
															@intSourceSegmentID		= @intSegmentID, 
															@intRequiredSegmentID	= DEFAULT

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
							

-- REF Segment (213) - Prior Coverage Months
SET @varLogMsg = 'REF Segment (213) - Prior Coverage Months'

SET	@intSegmentID = 213
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment	@intClientID 		= @intClientID,
														@intJobID 			= @intJobID,
														@intJobRunLogID		= @intJobRunLogID, 
														@intSegmentID 		= @intSegmentID, 
														@vcAdditionalClause	= '', 
														@intDetectChange	= 2,
														@intAddBackTerm 	= 2, 
														@intAddBackChange 	= 0

EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements	@intJobID, 
															@intSourceSegmentID		= @intSegmentID, 
															@intRequiredSegmentID	= DEFAULT

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
							

-- DTP Segment (214) - Member Level Dates
SET @varLogMsg = 'DTP Segment (214) - Member Level Dates'

SET	@intSegmentID = 214
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment	@intClientID 		= @intClientID,
														@intJobID 			= @intJobID,
														@intJobRunLogID		= @intJobRunLogID, 
														@intSegmentID 		= @intSegmentID, 
														@vcAdditionalClause	= '', 
														@intDetectChange	= 2,
														@intAddBackTerm 	= 2, 
														@intAddBackChange 	= 0

EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements	@intJobID, 
															@intSourceSegmentID		= @intSegmentID, 
															@intRequiredSegmentID	= DEFAULT

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/*** Make sure the DTP Items in the 2000 Loop are correct ***/
SET @varLogMsg = 'Exclude DTP with null DTP03_Date_Time_Period'

UPDATE	DO
SET		IncludeInFile			= 99
FROM	DataIO834DTP DO
WHERE	mapJobID				= @intJobID
	AND	mapSegmentID			= 214
	AND	DTP03_Date_Time_Period	IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

SET @varLogMsg = 'Exclude REF with null REF02_Reference_Ident'

UPDATE	DO
SET		IncludeInFile			= 99
FROM	DataIO834REF DO
WHERE	mapJobID				= @intJobID
	AND	mapSegmentID			= 213
	AND	REF02_Reference_Ident	IS NULL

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
