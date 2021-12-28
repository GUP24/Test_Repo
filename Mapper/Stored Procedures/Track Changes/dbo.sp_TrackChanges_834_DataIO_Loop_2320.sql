CREATE PROCEDURE stage.sp_TrackChanges_834_DataIO_Loop_2320
								(
								@intClientID		as int,
								@intJobID 			as int,
								@intJobRunLogID		as int,
								@intTestMode 		as int
								)


AS


/******************************************************************
Purpose :	This procedure will perform track changes for Loop 2320 from current data & archived data

Inputs  :   ClientID
			JobID
			JobRunLogID
			TestMode
		
Returns :   None

Authors	:	Bobby Viall			10/13/2010

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @varStoredProc	varchar(200)
DECLARE @varLogMsg		varchar(500)

DECLARE	@intSegmentID	int

-- COB Segment (257) - Coordination of Benefits
SET @varLogMsg = 'COB Segment (257) - Coordination of Benefits'

SET	@intSegmentID = 257
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment	@intClientID 		= @intClientID,
														@intJobID 			= @intJobID, 
														@intJobRunLogID		= @intJobRunLogID, 
														@intSegmentID 		= @intSegmentID, 
														@vcAdditionalClause = '',
														@intDetectChange	= 2,
														@intAddBackTerm 	= 2, 
														@intAddBackChange 	= 0
												
EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements	@intJobID 				= @intJobID, 
															@intSourceSegmentID		= @intSegmentID, 
															@intRequiredSegmentID	= DEFAULT
													
IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

-- REF Segment (258) - Additional Coordination of Benefits Identifiers
SET @varLogMsg = 'REF Segment (258) - Additional Coordination of Benefits Identifiers'

SET	@intSegmentID = 258
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment	@intClientID 		= @intClientID,
														@intJobID 			= @intJobID, 
														@intJobRunLogID		= @intJobRunLogID, 
														@intSegmentID 		= @intSegmentID, 
														@vcAdditionalClause = '',
														@intDetectChange	= 2,
														@intAddBackTerm 	= 2, 
														@intAddBackChange 	= 0
												
EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements	@intJobID 				= @intJobID, 
															@intSourceSegmentID		= @intSegmentID, 
															@intRequiredSegmentID	= DEFAULT
													
IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

-- N1 Segment (259) - Other Insurance Company Name
SET @varLogMsg = 'N1 Segment (259) - Other Insurance Company Name'

SET	@intSegmentID = 259
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment	@intClientID 		= @intClientID,
														@intJobID 			= @intJobID, 
														@intJobRunLogID		= @intJobRunLogID, 
														@intSegmentID 		= @intSegmentID, 
														@vcAdditionalClause = '',
														@intDetectChange	= 2,
														@intAddBackTerm 	= 2, 
														@intAddBackChange 	= 0
												
EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements	@intJobID 				= @intJobID, 
															@intSourceSegmentID		= @intSegmentID, 
															@intRequiredSegmentID	= DEFAULT
													
IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

-- DTP Segment (260) - Coordination of Benefits Eligibility Dates
SET @varLogMsg = 'DTP Segment (260) - Coordination of Benefits Eligibility Dates'

SET	@intSegmentID = 260
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment	@intClientID 		= @intClientID,
														@intJobID 			= @intJobID, 
														@intJobRunLogID		= @intJobRunLogID, 
														@intSegmentID 		= @intSegmentID, 
														@vcAdditionalClause = '',
														@intDetectChange	= 2,
														@intAddBackTerm 	= 2, 
														@intAddBackChange 	= 0
												
EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements	@intJobID 				= @intJobID, 
															@intSourceSegmentID		= @intSegmentID, 
															@intRequiredSegmentID	= DEFAULT
													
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
