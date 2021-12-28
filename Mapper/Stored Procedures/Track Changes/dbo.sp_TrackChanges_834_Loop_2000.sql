CREATE PROCEDURE stage.sp_TrackChanges_834_Loop_2000
								(
								@intEmployersID		as int,
								@intJobsID 			as int,
								@intTestMode 		as int,
								@intFileLoadLogID	as int
								)


AS


/******************************************************************
Purpose :	This Proc will perform track changes for Loop 2000 from current data & archived data

Inputs  :   EmployersID, JobID
		
Returns :  	None


History:	Christopher Richards			Created

			Nathan Johnson			07/09/2004	Modified
			Added code to change INS03 code to '024' (Cancel/Term) if the 
			DTP*357 date is not null.
		
			Richard W Collins		11/03/2005	Modified
			TD # 384, ITG #32006
			Removed code on 7/9/2004 per Nathan- it was only coded for Brevard C05 with the mapJobsID = 438


*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@intSegmentID	int

--INS Segment (9) - Member Level Detail
SET	@intSegmentID = 9
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 		= @intJobsID, 
						@intSegmentID 		= @intSegmentID, 
						@vcAdditionalClause 	= '',
						@intDetectChange	= 2,
						@intAddBackTerm 	= 2, 
						@intAddBackChange 	= 0
												
EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
							@intSourceSegmentID = @intSegmentID, 
							@intRequiredSegmentID = DEFAULT

--REF Segment (10) - Subscriber Number
SET	@intSegmentID = 10
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 		= @intJobsID, 
						@intSegmentID 		= @intSegmentID, 
						@vcAdditionalClause 	= '', 
						@intDetectChange	= 2,
						@intAddBackTerm 	= 2, 
						@intAddBackChange 	= 0

EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
							@intSourceSegmentID = @intSegmentID, 
							@intRequiredSegmentID = DEFAULT

--REF Segment (11) - Member Policy Number
SET	@intSegmentID = 11
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 		= @intJobsID, 
						@intSegmentID 		= @intSegmentID, 
						@vcAdditionalClause 	= '', 
						@intDetectChange	= 2,
						@intAddBackTerm 	= 2, 
						@intAddBackChange 	= 0

EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
							@intSourceSegmentID = @intSegmentID, 
							@intRequiredSegmentID = DEFAULT

--REF Segment (12) - Member Identification Number
SET	@intSegmentID = 12
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 		= @intJobsID, 
						@intSegmentID 		= @intSegmentID, 
						@vcAdditionalClause 	= '', 
						@intDetectChange	= 2,
						@intAddBackTerm 	= 2, 
						@intAddBackChange 	= 0

EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
							@intSourceSegmentID = @intSegmentID, 
							@intRequiredSegmentID = DEFAULT

--REF Segment (13) - Prior Coverage Months
SET	@intSegmentID = 13
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 		= @intJobsID, 
						@intSegmentID 		= @intSegmentID, 
						@vcAdditionalClause 	= '', 
						@intDetectChange	= 2,
						@intAddBackTerm 	= 2, 
						@intAddBackChange 	= 0

EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
							@intSourceSegmentID = @intSegmentID, 
							@intRequiredSegmentID = DEFAULT

--REF Segment (14) - Member Level Dates
SET	@intSegmentID = 14
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 		= @intJobsID, 
						@intSegmentID 		= @intSegmentID, 
						@vcAdditionalClause 	= '', 
						@intDetectChange	= 2,
						@intAddBackTerm 	= 2, 
						@intAddBackChange 	= 0

EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
							@intSourceSegmentID = @intSegmentID, 
							@intRequiredSegmentID = DEFAULT


-- njohnson 7/9/2004...
-- Change INS03 code to '024' (Cancel/Term) if the DTP*357 date is not null

-- Removed per TD #384 and ITG #32006
/*

UPDATE 	INS
SET	INS03_Maintenance_Type_Code = '024'
FROM 	DataOut834INS INS
JOIN	DataOut834DTP DTP ON INS.mapJobsID = DTP.mapJobsID
			AND INS.MapperID = DTP.MapperID
			AND dbo.ParentDMTableID(DTP.mapDMTableID, DEFAULT) = INS.mapDMTableID
WHERE 	INS.mapJobsID = 438
AND	DTP01_Date_Time_Qualifier = '357'
AND 	DTP03_Date_Time_Period IS NOT NULL
AND	INS03_Maintenance_Type_Code = '030'									
*/

/***Make sure the DTP Items in the 2000 Loop are correct****/
UPDATE	DO
SET		IncludeInFile = 99
FROM	DataOut834DTP DO
WHERE	mapJobsID = @intJobsID
AND		mapSegmentID = 14
--AND		DTP01_Date_Time_Qualifier IN ('337','357')
AND		DTP03_Date_Time_Period IS NULL

UPDATE	DO
SET		IncludeInFile = 99
FROM	DataOut834REF DO
WHERE	mapJobsID = @intJobsID
AND		mapSegmentID = 13
AND		REF02_Reference_Ident IS NULL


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
