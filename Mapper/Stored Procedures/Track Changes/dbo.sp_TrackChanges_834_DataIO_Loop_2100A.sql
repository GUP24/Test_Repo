CREATE PROCEDURE stage.sp_TrackChanges_834_DataIO_Loop_2100A
						(
						@intClientID		as int,
						@intJobID 			as int,
						@intJobRunLogID		as int,
						@intTestMode 		as int
						)


AS


/******************************************************************
Purpose : 	This procedure will perform track changes for Loop 2100A from current data & archived data

Inputs  :   ClientID
			JobID
			JobRunLogID
			TestMode
		
Returns :   None

Authors	:	Bobby Viall			10/12/2010

History	:	Bobby Viall			05/26/2011
					Corrected call to sp_br_DataIO_DynamicMapping to include all necessary parameters

Notes	:
			
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @varStoredProc	varchar(200)
DECLARE @varLogMsg		varchar(500)

DECLARE	@intSegmentID	int

-- NM1 Segment (215) - Member Name
SET @varLogMsg = 'NM1 Segment (215) - Member Name'

SET	@intSegmentID = 215
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment	@intClientID 			= @intClientID,
														@intJobID				= @intJobID, 
														@intJobRunLogID			= @intJobRunLogID, 
														@intSegmentID 			= @intSegmentID, 
														@vcAdditionalClause 	= '',
														@intDetectChange		= 2,
														@intAddBackTerm 		= 2, 
														@intAddBackChange 		= 0
						
EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements	@intJobID, 
															@intSourceSegmentID		= @intSegmentID, 
															@intRequiredSegmentID	= DEFAULT

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	
															
-- PER Segment (216) - Member Communications Numbers
SET @varLogMsg = 'PER Segment (216) - Member Communications Numbers'

SET	@intSegmentID = 216
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment	@intClientID 			= @intClientID,
														@intJobID 				= @intJobID, 
														@intJobRunLogID			= @intJobRunLogID, 
														@intSegmentID 			= @intSegmentID, 
														@vcAdditionalClause 	= '',
														@intDetectChange		= 2,
														@intAddBackTerm 		= 2, 
														@intAddBackChange 		= 0
						
EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements	@intJobID, 
														@intSourceSegmentID		= @intSegmentID, 
														@intRequiredSegmentID	= DEFAULT

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	
														
-- N3 Segment (217) - Member Residence Street Address
SET @varLogMsg = 'N3 Segment (217) - Member Residence Street Address'

SET	@intSegmentID = 217
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment	@intClientID 			= @intClientID,
														@intJobID 				= @intJobID, 
														@intJobRunLogID			= @intJobRunLogID, 
														@intSegmentID 			= @intSegmentID, 
														@vcAdditionalClause 	= '',
														@intDetectChange		= 2,
														@intAddBackTerm 		= 2, 
														@intAddBackChange 		= 0
						
EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements	@intJobID, 
															@intSourceSegmentID		= @intSegmentID, 
															@intRequiredSegmentID	= DEFAULT

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	
															
-- N4 Segment (218) - Member Residence City, State, Zip Code
SET @varLogMsg = 'N4 Segment (218) - Member Residence City, State, Zip Code'

SET	@intSegmentID = 218
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment	@intClientID 			= @intClientID,
														@intJobID 				= @intJobID, 
														@intJobRunLogID			= @intJobRunLogID, 
														@intSegmentID 			= @intSegmentID, 
														@vcAdditionalClause 	= '',
														@intDetectChange		= 2,
														@intAddBackTerm 		= 2, 
														@intAddBackChange 		= 0
						
EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements	@intJobID, 
															@intSourceSegmentID		= @intSegmentID, 
															@intRequiredSegmentID	= DEFAULT

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	
															
-- DMG Segment (219) - Member Demographics
SET @varLogMsg = 'DMG Segment (219) - Member Demographics'

SET	@intSegmentID = 219
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment	@intClientID 			= @intClientID,
														@intJobID 				= @intJobID,
														@intJobRunLogID			= @intJobRunLogID,  
														@intSegmentID 			= @intSegmentID, 
														@vcAdditionalClause 	= '',
														@intDetectChange		= 2,
														@intAddBackTerm 		= 2, 
														@intAddBackChange 		= 0
						
EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements	@intJobID, 
															@intSourceSegmentID		= @intSegmentID, 
															@intRequiredSegmentID	= DEFAULT

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	
															
-- ICM Segment (220) - Member Income
SET @varLogMsg = 'ICM Segment (220) - Member Income'

SET	@intSegmentID = 220
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment	@intClientID 			= @intClientID,
														@intJobID 				= @intJobID, 
														@intJobRunLogID			= @intJobRunLogID, 
														@intSegmentID 			= @intSegmentID, 
														@vcAdditionalClause 	= '',
														@intDetectChange		= 2,
														@intAddBackTerm 		= 2, 
														@intAddBackChange 		= 0
						
EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements	@intJobID, 
															@intSourceSegmentID		= @intSegmentID, 
															@intRequiredSegmentID	= DEFAULT

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	
															
-- AMT Segment (221) - Member Policy Amounts
SET @varLogMsg = 'AMT Segment (221) - Member Policy Amounts'

SET	@intSegmentID = 221
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment	@intClientID 			= @intClientID,
														@intJobID 				= @intJobID, 
														@intJobRunLogID			= @intJobRunLogID, 
														@intSegmentID 			= @intSegmentID, 
														@vcAdditionalClause 	= '',
														@intDetectChange		= 2,
														@intAddBackTerm 		= 2, 
														@intAddBackChange 		= 0
						
EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements	@intJobID, 
															@intSourceSegmentID		= @intSegmentID, 
															@intRequiredSegmentID	= DEFAULT

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	
															
-- HLH Segment (222) - Member Health Information
SET @varLogMsg = 'HLH Segment (222) - Member Health Information'

SET	@intSegmentID = 222
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment	@intClientID 			= @intClientID,
														@intJobID 				= @intJobID, 
														@intJobRunLogID			= @intJobRunLogID, 
														@intSegmentID 			= @intSegmentID, 
														@vcAdditionalClause 	= '',
														@intDetectChange		= 2,
														@intAddBackTerm 		= 2, 
														@intAddBackChange		= 0
						
EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements	@intJobID, 
															@intSourceSegmentID		= @intSegmentID, 
															@intRequiredSegmentID	= DEFAULT

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	
															
-- LUI Segment (223) - Member Language
SET @varLogMsg = 'LUI Segment (223) - Member Language'

SET	@intSegmentID = 223
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment	@intClientID 			= @intClientID,
														@intJobID 				= @intJobID, 
														@intJobRunLogID			= @intJobRunLogID, 
														@intSegmentID 			= @intSegmentID, 
														@vcAdditionalClause 	= '',
														@intDetectChange		= 2,
														@intAddBackTerm 		= 2, 
														@intAddBackChange 		= 0
						
EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements	@intJobID, 
															@intSourceSegmentID		= @intSegmentID, 
															@intRequiredSegmentID	= DEFAULT

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


/**************************************************************************************************************
	Send demographic data in Loop 2100A instead of the data which was archived on the previous file run.
**************************************************************************************************************/
-- Subscriber N3
SET @varLogMsg = 'Update: Subscriber N3'

UPDATE	DO
SET		N301_Address_Information	= 	EM.[Address1],
		N302_Address_Information	=	CASE 
											WHEN (EM.[Zip] = '99999' or EM.[State] = 'FC')
											THEN NULL 
											ELSE EM.[Address2]
										END
FROM	DataIO834N3 DO
INNER JOIN	DataIOMember EM	
	ON	DO.[mapJobID] 			= EM.[mapJobID]
	AND DO.[MemberID] 			= EM.[MemberID]
	AND DO.[mapDirectionFlag]	= EM.[mapDirectionFlag]
WHERE	DO.[mapJobID]			= @intJobID
	AND EM.[mapDirectionFlag]	= 0
	AND	DO.[mapActionCode]		= 'T'
	AND	DO.[IsSubscriber]		= 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

-- Dependent N3
SET @varLogMsg = 'Update: Dependent N3'

UPDATE	DO
SET		N301_Address_Information	= 	DE.[Address1],
		N302_Address_Information	=	CASE 
											WHEN (DE.[Zip] = '99999' or DE.[State] = 'FC')	THEN NULL
											ELSE DE.[Address2]
										END
FROM	DataIO834N3 DO
INNER JOIN	DataIOMember DE	
	ON	DO.[mapJobID] 			= DE.[mapJobID]
	AND DO.[MemberID]			= DE.[MemberID]
	AND DO.[mapDirectionFlag]	= DE.[mapDirectionFlag]
WHERE	DO.[mapJobID]			= @intJobID
	AND DE.[mapDirectionFlag]	= 0
	AND	DO.[mapActionCode]		= 'T'
	AND	DO.[IsSubscriber]		= 0

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


-- Subscriber N4
SET @varLogMsg = 'Update: Subscriber N4'

UPDATE	DO
SET		N401_City_Name 			= 	EM.[City],
		N402_State_Or_Prov_Code =	CASE 
										WHEN (EM.[Zip] = '99999' or EM.[State] = 'FC')	THEN CASE 
																								WHEN EM.[Country] = 'CA'
																								THEN EM.[State] 
																								ELSE NULL
																							END 
										ELSE EM.State
									END,
		N403_Postal_Code		= 	CASE 
										WHEN (EM.[Zip] = '99999' or EM.[State] = 'FC')	THEN EM.[Address2]
										ELSE ISNULL(EM.[Zip],'')
									END,
		N404_Country_Code 		= 	CASE 
										WHEN (EM.[Zip] = '99999' or EM.[State] = 'FC')	THEN EM.[Country]
										ELSE NULL
									END
FROM	DataIO834N4 DO
INNER JOIN	DataIOMember EM	
	ON	DO.[mapJobID]			= EM.[mapJobID]
	AND DO.[MemberID]			= EM.[MemberID]
	AND DO.[mapDirectionFlag]	= EM.[mapDirectionFlag]
WHERE	DO.[mapJobID]			= @intJobID
	AND EM.[mapDirectionFlag]	= 0
	AND	DO.[mapActionCode]		= 'T'
	AND	DO.[IsSubscriber]		= 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


-- Dependent N4
SET @varLogMsg = 'Update: Dependent N4'

UPDATE	DO
SET		N401_City_Name 			= 	DE.[City],
		N402_State_Or_Prov_Code =	CASE 
										WHEN (DE.[Zip] = '99999' or DE.[State] = 'FC')	THEN CASE
																									WHEN DE.[Country] = 'CA'
																									THEN DE.[State] 
																									ELSE NULL
																								END 
										ELSE DE.State
									END,
		N403_Postal_Code		= 	CASE 
										WHEN (DE.[Zip] = '99999' or DE.[State] = 'FC')	THEN DE.[Address2]
										ELSE ISNULL(DE.[Zip],'')
									END,
		N404_Country_Code 		= 	CASE 
										WHEN (DE.[Zip] = '99999' or DE.[State] = 'FC')	THEN DE.[Country]
										ELSE NULL
									END
FROM	DataIO834N4 DO
INNER JOIN	DataIOMember DE	
	ON	DO.[mapJobID] 			= DE.[mapJobID]
	AND DO.[MemberID]			= DE.[MemberID]
	AND DO.[mapDirectionFlag]	= DE.[mapDirectionFlag]
WHERE	DO.[mapJobID]			= @intJobID
	AND DE.[mapDirectionFlag]	= 0	
	AND	DO.[mapActionCode]		= 'T'
	AND	DO.[IsSubscriber]		= 0

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END



/*******************************************************************************************
	If there were any changes to the NM1 or DMG, we will add a 070 Record (Loop 2100B).
	(Only do this for full audit files, not change-only.)
	
	If Send2100B = 1 then allow 2100B to be sent if configured.
*******************************************************************************************/
SET @varLogMsg = 'Registry Key: Send2100B'

DECLARE @varJobKeyValue as varchar(255)
EXEC sp_mapGetDBRegValue	@intClientID, 
							@intJobID, 
							'Send2100B', 
							@varJobKeyValue OUTPUT 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

SET @varLogMsg = 'Add the 070 Record (Loop 2100B)'

DECLARE @AuditMode int

SELECT 	@AuditMode	= AuditMode
FROM	mapJobsPrefs
WHERE	mapJobsID	= @intJobID

IF (@AuditMode=0 OR ISNULL(@varJobKeyValue,'') = '1')
	BEGIN
		-- Do the Dynamic Mapping (Copies NM1 and DMG from the Archive).	
		EXEC sp_br_DataIO_DynamicMapping	@intClientID, 
											@intJobID,
											7,
											@intJobRunLogID, 
											99	
		
		
		EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements	@intJobID, 
																	@intSourceSegmentID		= 224, 
																	@intRequiredSegmentID	= DEFAULT
									
		EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements	@intJobID, 
																	@intSourceSegmentID		= 225, 
																	@intRequiredSegmentID	= DEFAULT
		
		-- Change the 2100A Loop to reflect a '74' instaed of 'IL'
		UPDATE	DOA
		SET		[NM101_Entity_ID_Code]	= '74'
		FROM	DataIO834NM1 DOA
		INNER JOIN DataIO834NM1 DOB
			ON	DOA.[mapJobID]			= DOB.[mapJobID]
			AND DOA.[MemberID]			= DOB.[MemberID]
			AND DOA.[mapDirectionFlag]	= DOB.[mapDirectionFlag]
			AND DOA.[mapSegmentID]		= 215
			AND DOB.[mapSegmentID]		= 224
		WHERE	DOA.[mapJobID]			= @intJobID
			AND DOA.[mapDirectionFlag]	= 0
			AND	(	DOA.[mapActionCode]	IS NOT NULL 
				OR	DOB.[mapActionCode]	IS NOT NULL)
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
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
