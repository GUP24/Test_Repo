CREATE PROCEDURE stage.sp_TrackChanges_834_Loop_2100A
						(
						@intEmployersID		as int,
						@intJobsID 		as int,
						@intTestMode 		as int,
						@intFileLoadLogID	as int
						)


AS


/******************************************************************
Purpose : 	

Inputs  :  	EmployersID, JobID
		
Returns :  	None

Authors	:	Christopher Richards		$Date

History:	Nathan Johnson		05/11/2004	Modified
			Changed logic that changes NM101 to '74' where there were any changes  to NM1 or DMG.
			We ACTUALLY only want this to be '74' if NM1 data has changed... it should remain
			'IL' if only DMG data has changed (TD 608).

			Nathan Johnson		09/30/2004	Modified
			Changed proc so that Dynamic Mapping on Process Group 99 (Loop 2100B) will only run
			if this is a change-only file.  According to TD #1439, Loop 2100B should not be sent
			on full audit files.
			
			Richard W Collins	12/20/2005	Modified
			TD #782 (BAEDI).  Added code to send Campus Demographic data in Loop 2100A instead of the 
			data which was archived on the previous file run.

			Richard W Collins	11/27/2007	TD #2679 (BAEDI) and ITG #67960
			Modified to allow registry key Send2100B to send 2100B loop if configured.
			(This is the opposite of the requirement by Sharon on 9/30/2004 above)
			
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@intSegmentID	int

--INS Segment (9) - Member Level Detail
SET	@intSegmentID = 15
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID = @intJobsID, 
						@intSegmentID 		= @intSegmentID, 
						@vcAdditionalClause 	= '',
						@intDetectChange	= 2,
						@intAddBackTerm 	= 2, 
						@intAddBackChange 	= 0
						
EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
							@intSourceSegmentID = @intSegmentID, 
							@intRequiredSegmentID = DEFAULT
--INS Segment (9) - Member Level Detail
SET	@intSegmentID = 16
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 		= @intJobsID, 
						@intSegmentID 		= @intSegmentID, 
						@vcAdditionalClause 	= '',
						@intDetectChange	= 2,
						@intAddBackTerm 	= 2, 
						@intAddBackChange 	= 0
						
EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
							@intSourceSegmentID = @intSegmentID, 
							@intRequiredSegmentID = DEFAULT
--INS Segment (9) - Member Level Detail
SET	@intSegmentID = 17
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 		= @intJobsID, 
						@intSegmentID 		= @intSegmentID, 
						@vcAdditionalClause 	= '',
						@intDetectChange	= 2,
						@intAddBackTerm 	= 2, 
						@intAddBackChange 	= 0
						
EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
							@intSourceSegmentID = @intSegmentID, 
							@intRequiredSegmentID = DEFAULT
--INS Segment (9) - Member Level Detail
SET	@intSegmentID = 18
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 		= @intJobsID, 
						@intSegmentID 		= @intSegmentID, 
						@vcAdditionalClause 	= '',
						@intDetectChange	= 2,
						@intAddBackTerm 	= 2, 
						@intAddBackChange 	= 0
						
EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
							@intSourceSegmentID = @intSegmentID, 
							@intRequiredSegmentID = DEFAULT
--INS Segment (9) - Member Level Detail
SET	@intSegmentID = 19
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 		= @intJobsID, 
						@intSegmentID 		= @intSegmentID, 
						@vcAdditionalClause 	= '',
						@intDetectChange	= 2,
						@intAddBackTerm 	= 2, 
						@intAddBackChange 	= 0
						
EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
							@intSourceSegmentID = @intSegmentID, 
							@intRequiredSegmentID = DEFAULT
--INS Segment (9) - Member Level Detail
SET	@intSegmentID = 20
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 		= @intJobsID, 
						@intSegmentID 		= @intSegmentID, 
						@vcAdditionalClause 	= '',
						@intDetectChange	= 2,
						@intAddBackTerm 	= 2, 
						@intAddBackChange 	= 0
						
EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
							@intSourceSegmentID = @intSegmentID, 
							@intRequiredSegmentID = DEFAULT
--INS Segment (9) - Member Level Detail
SET	@intSegmentID = 21
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 		= @intJobsID, 
						@intSegmentID 		= @intSegmentID, 
						@vcAdditionalClause 	= '',
						@intDetectChange	= 2,
						@intAddBackTerm 	= 2, 
						@intAddBackChange 	= 0
						
EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
							@intSourceSegmentID = @intSegmentID, 
							@intRequiredSegmentID = DEFAULT
--INS Segment (9) - Member Level Detail
SET	@intSegmentID = 22
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 		= @intJobsID, 
						@intSegmentID 		= @intSegmentID, 
						@vcAdditionalClause 	= '',
						@intDetectChange	= 2,
						@intAddBackTerm 	= 2, 
						@intAddBackChange 	= 0
						
EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
							@intSourceSegmentID = @intSegmentID, 
							@intRequiredSegmentID = DEFAULT
--INS Segment (9) - Member Level Detail
SET	@intSegmentID = 23
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 		= @intJobsID, 
						@intSegmentID 		= @intSegmentID, 
						@vcAdditionalClause 	= '',
						@intDetectChange	= 2,
						@intAddBackTerm 	= 2, 
						@intAddBackChange 	= 0
						
EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
							@intSourceSegmentID = @intSegmentID, 
							@intRequiredSegmentID = DEFAULT


/******************************************************************

	Richard W Collins	12/20/2005	Modified
	TD #782 (BAEDI).  Added code to send Campus Demographic data in Loop 2100A instead of the 
	data which was archived on the previous file run.

******************************************************************/

--Subscriber N3
UPDATE	DO
SET		N301_Address_Information = 	BAFFEM.[Address],
		N302_Address_Information =	CASE WHEN (BAFFEM.ZipCode = '99999' or BAFFEM.State='FC')
										THEN NULL 
										ELSE BAFFEM.Address2
									END
FROM	DataOut834N3 DO
		INNER JOIN	DataOutSingleBAFFEmployees BAFFEM	ON	DO.[mapJobsID] 				= BAFFEM.[mapJobsID]
														AND DO.[MapperID] 				= BAFFEM.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		DO.[IsSubscriber] = 1

--Dependent N3
UPDATE	DO
SET		N301_Address_Information = 	BAFFDE.[Address],
		N302_Address_Information =	CASE WHEN (BAFFDE.ZipCode = '99999' or BAFFDE.State='FC')
										THEN NULL
										ELSE BAFFDE.Address2
									END
FROM	DataOut834N3 DO
		INNER JOIN	DataOutSingleBAFFEmployees BAFFEM	ON	DO.[mapJobsID] 				= BAFFEM.[mapJobsID]
														AND DO.[MapperID]				= BAFFEM.[MapperID]
		INNER JOIN DataOutSingleBAFFDependents BAFFDE 	ON 	BAFFEM.[mapJobsID] 			= BAFFDE.[mapJobsID]
														AND BAFFEM.[PersonsMapperID]	= BAFFDE.[PersonsMapperID]
		
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		DO.[IsSubscriber] = 0


--Subscriber N4
UPDATE	DO
SET		N401_City_Name 			= 	BAFFEM.[City],
		N402_State_Or_Prov_Code =	CASE WHEN (BAFFEM.ZipCode = '99999' or BAFFEM.State='FC')
										THEN 
											CASE WHEN BAFFEM.Country='CA'
												 THEN BAFFEM.State 
												 ELSE NULL
											END 
										ELSE
											BAFFEM.State
									END,
		N403_Postal_Code		= 	CASE WHEN (BAFFEM.ZipCode = '99999' or BAFFEM.State='FC')
										THEN BAFFEM.Address2
										ELSE ISNULL(BAFFEM.ZipCode,'') + ISNULL(BAFFEM.ZipCodeExtension,'')
									END,
		N404_Country_Code 		= 	CASE WHEN (BAFFEM.ZipCode = '99999' or BAFFEM.State='FC') 
										THEN BAFFEM.Country
										ELSE NULL
									END
FROM	DataOut834N4 DO
		INNER JOIN	DataOutSingleBAFFEmployees BAFFEM	ON	DO.[mapJobsID] 				= BAFFEM.[mapJobsID]
														AND DO.[MapperID] 				= BAFFEM.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		DO.[IsSubscriber] = 1


--Dependentr N4
UPDATE	DO
SET		N401_City_Name 			= 	BAFFDE.[City],
		N402_State_Or_Prov_Code =	CASE WHEN (BAFFDE.ZipCode = '99999' or BAFFDE.State='FC')
										THEN 
											CASE WHEN BAFFDE.Country='CA'
												 THEN BAFFDE.State 
												 ELSE NULL
											END 
										ELSE
											BAFFDE.State
									END,
		N403_Postal_Code		= 	CASE WHEN (BAFFDE.ZipCode = '99999' or BAFFDE.State='FC')
										THEN BAFFDE.Address2
										ELSE ISNULL(BAFFDE.ZipCode,'') + ISNULL(BAFFDE.ZipCodeExtension,'')
									END,
		N404_Country_Code 		= 	CASE WHEN (BAFFDE.ZipCode = '99999' or BAFFDE.State='FC') 
										THEN BAFFDE.Country
										ELSE NULL
									END
FROM	DataOut834N4 DO
		INNER JOIN	DataOutSingleBAFFEmployees BAFFEM	ON	DO.[mapJobsID] 				= BAFFEM.[mapJobsID]
														AND DO.[MapperID]				= BAFFEM.[MapperID]
		INNER JOIN DataOutSingleBAFFDependents BAFFDE 	ON 	BAFFEM.[mapJobsID] 			= BAFFDE.[mapJobsID]
														AND BAFFEM.[PersonsMapperID]	= BAFFDE.[PersonsMapperID]
		
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		DO.[IsSubscriber] = 0

/******************************************************************
	END TD #782 (BAEDI)
******************************************************************/




-- If there were any changes to the NM1 or DMG, we will add a 070 Record (Loop 2100B).
-- (Only do this for full audit files, not change-only.)

-- TD #2679
-- Retrieve new registry key Send2100B value
-- if Send2100B = 1 then allow 2100B to be sent if configured.
DECLARE @varJobKeyValue as varchar(255)
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'Send2100B', @varJobKeyValue OUTPUT  
-- TD #2679 Registry key end

DECLARE @AuditMode int
SELECT 	@AuditMode = AuditMode
FROM	mapJobsPrefs
WHERE	mapJobsID = @intJobsID

-- IF condition modified per TD #2679
IF (@AuditMode=0 OR ISNULL(@varJobKeyValue,'') = '1')
--IF @AuditMode=0  (removed on #2679)
BEGIN
	-- Do the Dynamic Mapping (Copies NM1 and DMG from the Archive).	
	EXEC sp_br_DynamicMapping @intEmployersID, @intJobsID, @intFileLoadLogID, 99
	
	
	
	EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
								@intSourceSegmentID = 24, 
								@intRequiredSegmentID = DEFAULT
								
	EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
								@intSourceSegmentID = 25, 
								@intRequiredSegmentID = DEFAULT
	
	-- Change the 2100A Loop to reflect a '74' instaed of 'IL'
	UPDATE	DOA
	SET		NM101_Entity_ID_Code = '74'
	FROM	DataOut834NM1 DOA
			INNER JOIN DataOut834NM1 DOB
				ON DOA.mapJobsID = DOB.mapJobsID
				AND DOA.MapperID = DOB.MapperID
				AND DOA.mapSegmentID = 15
				AND DOB.mapSegmentID = 24
	WHERE	DOA.mapJobsID = @intJobsID
	--AND	DOA.ActionFlag IS NOT NULL      -- njohnson 5/11/2004
	--AND	DOB.ActionFlag IS NOT NULL      -- njohnson 5/11/2004
	AND	(DOA.ActionFlag IS NOT NULL OR DOB.ActionFlag IS NOT NULL)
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
