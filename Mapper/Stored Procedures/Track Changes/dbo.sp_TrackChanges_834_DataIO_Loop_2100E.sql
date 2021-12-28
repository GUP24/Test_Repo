CREATE PROCEDURE stage.sp_TrackChanges_834_DataIO_Loop_2100E
								(
								@intClientID		as int,
								@intJobID 			as int,
								@intJobRunLogID		as int,
								@intTestMode 		as int
								)


AS


/******************************************************************
Purpose :	This procedure will perform track changes for Loop 2100E from current data & archived data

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


-- NM1 Segment (233) - Member School
SET @varLogMsg = 'NM1 Segment (233) - Member School'

SET	@intSegmentID = 233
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
	
	
-- PER Segment (234) - Member School Communications Numbers
SET @varLogMsg = 'PER Segment (234) - Member School Communications Numbers'

SET	@intSegmentID = 234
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
	
	
-- N3 Segment (235) - Member School Street Address 
SET @varLogMsg = 'N3 Segment (235) - Member School Street Address'

SET	@intSegmentID = 235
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
	
	
-- N4 Segment (236) - Member School City, State, Zip
SET @varLogMsg = 'N4 Segment (236) - Member School City, State, Zip'

SET	@intSegmentID = 236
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
