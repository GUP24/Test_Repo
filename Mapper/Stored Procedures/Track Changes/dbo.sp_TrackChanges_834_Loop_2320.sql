CREATE PROCEDURE stage.sp_TrackChanges_834_Loop_2320
								(
								@intEmployersID		as int,
								@intJobsID 			as int,
								@intTestMode 		as int,
								@intFileLoadLogID	as int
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

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@intSegmentID	int

--NM1 Segment (29) - Member Employer
SET	@intSegmentID = 57
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 			= @intJobsID, 
												@intSegmentID 		= @intSegmentID, 
												@vcAdditionalClause = '',
												@intDetectChange	= 2,
												@intAddBackTerm 	= 2, 
												@intAddBackChange 	= 0
												
EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
													@intSourceSegmentID = @intSegmentID, 
													@intRequiredSegmentID = DEFAULT

--NM1 Segment (29) - Member Employer
SET	@intSegmentID = 58
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 			= @intJobsID, 
												@intSegmentID 		= @intSegmentID, 
												@vcAdditionalClause = '',
												@intDetectChange	= 2,
												@intAddBackTerm 	= 2, 
												@intAddBackChange 	= 0
												
EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
													@intSourceSegmentID = @intSegmentID, 
													@intRequiredSegmentID = DEFAULT

--NM1 Segment (29) - Member Employer
SET	@intSegmentID = 59
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 			= @intJobsID, 
												@intSegmentID 		= @intSegmentID, 
												@vcAdditionalClause = '',
												@intDetectChange	= 2,
												@intAddBackTerm 	= 2, 
												@intAddBackChange 	= 0
												
EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
													@intSourceSegmentID = @intSegmentID, 
													@intRequiredSegmentID = DEFAULT

--NM1 Segment (29) - Member Employer
SET	@intSegmentID = 60
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 			= @intJobsID, 
												@intSegmentID 		= @intSegmentID, 
												@vcAdditionalClause = '',
												@intDetectChange	= 2,
												@intAddBackTerm 	= 2, 
												@intAddBackChange 	= 0
												
EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
													@intSourceSegmentID = @intSegmentID, 
													@intRequiredSegmentID = DEFAULT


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
