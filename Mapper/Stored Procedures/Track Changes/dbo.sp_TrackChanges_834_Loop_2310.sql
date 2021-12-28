CREATE PROCEDURE stage.sp_TrackChanges_834_Loop_2310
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

History:	Richard W Collins	07/13/2006	Modified
			TD #1489 - Added AdditionalInformation to track changes to join on ProductBAFFCode
			since this can cause terms to not show on the file if an 834 file has 2 or more products
			AND the person is in a non-opt out option in one product and not the other.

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


--NM1 Segment (52) - Loop 2310 LX
SET	@intSegmentID = 52
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 			= @intJobsID, 
												@intSegmentID 		= @intSegmentID, 
												@vcAdditionalClause = ' AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''') ',
												@intDetectChange	= 2,
												@intAddBackTerm 	= 2, 
												@intAddBackChange 	= 0
												
EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
													@intSourceSegmentID = @intSegmentID, 
													@intRequiredSegmentID = DEFAULT

--NM1 Segment (53) - Loop 2310 NM1
SET	@intSegmentID = 53
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 			= @intJobsID, 
												@intSegmentID 		= @intSegmentID, 
												@vcAdditionalClause = ' AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''') ',
												@intDetectChange	= 2,
												@intAddBackTerm 	= 2, 
												@intAddBackChange 	= 0
												
EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
													@intSourceSegmentID = @intSegmentID, 
													@intRequiredSegmentID = DEFAULT

--NM1 Segment (54) - Loop 2310 N4
SET	@intSegmentID = 54
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 			= @intJobsID, 
												@intSegmentID 		= @intSegmentID, 
												@vcAdditionalClause = ' AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''') ',
												@intDetectChange	= 2,
												@intAddBackTerm 	= 2, 
												@intAddBackChange 	= 0
												
EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
													@intSourceSegmentID = @intSegmentID, 
													@intRequiredSegmentID = DEFAULT

--NM1 Segment (55) - Loop 2310 PER
SET	@intSegmentID = 55
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 			= @intJobsID, 
												@intSegmentID 		= @intSegmentID, 
												@vcAdditionalClause = ' AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''') ',
												@intDetectChange	= 2,
												@intAddBackTerm 	= 2, 
												@intAddBackChange 	= 0
												
EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
													@intSourceSegmentID = @intSegmentID, 
													@intRequiredSegmentID = DEFAULT

--NM1 Segment (56) - Loop 2310 PLA
SET	@intSegmentID = 56
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 			= @intJobsID, 
												@intSegmentID 		= @intSegmentID, 
												@vcAdditionalClause = ' AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''') ',
												@intDetectChange	= 2,
												@intAddBackTerm 	= 2, 
												@intAddBackChange 	= 0
												
EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
													@intSourceSegmentID = @intSegmentID, 
													@intRequiredSegmentID = DEFAULT


UPDATE	DO
SET		IncludeInFile = 99
FROM	DataOut834LX DO
		LEFT JOIN DataOut834NM1 DO1
			ON DO.mapJobsID = DO1.mapJobsID
			AND	DO.MapperID = DO1.MapperID
			AND DO.LoopRepeatCount = DO1.LoopRepeatCount
			AND	DO.mapSegmentID = 52
			AND	DO1.mapSegmentID = 53
WHERE	DO.mapJobsID = @intJobsID
and		DO1.mapJobsID IS NULL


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
