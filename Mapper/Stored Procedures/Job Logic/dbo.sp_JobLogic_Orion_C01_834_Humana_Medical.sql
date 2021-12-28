CREATE PROCEDURE [STAGE].[sp_JobLogic_Orion_C01_834_Humana_Medical]
	(  
		@intEmployersID  	as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
	)  

AS

/******************************************************************
Purpose :	This Proc will run Job specific logic for the 834 data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui			11/11/2006

History:	Richard W Collins	10/30/2007	TD #2590 (BAEDI) and ITG #65435
			Added Update statements to work with new plan codes for 2008
		
			Bobby Viall			11/20/2008	TD #3207
			Added "car.[mapJobsID] = @intJobsID" to Pre-TC update statements to account for concurrent CY & NY files

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 95
SET		@intJobsID 			= 970
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0

EXEC 	[dbo].[sp_JobLogic_Orion_C01_834_Humana_Medical]	@intEmployersID, 
															@intJobsID,
															@intLogLoadID,
															@intTestMode,
															@intAuditMode,
															@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@numIsaRecordID			numeric
DECLARE	@numGsRecordID			numeric
DECLARE	@numStRecordID			numeric
DECLARE	@num1000C				numeric

DECLARE	@varIsaID				varchar(15)
DECLARE	@varGsID				varchar(15)
DECLARE	@varStID				varchar(15)

DECLARE	@varBGN08				varchar(2)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

DECLARE	@intFileLoadLogID		int

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 95
	SET		@intJobsID 			= 970
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET	@intFileLoadLogID = @intLogLoadID

SET @varStoredProc = 'sp_JobLogic_Orion_C01_834_Humana_Medical'

SET @varLogMsg = 'sp_834_GetInterchangeCtrlNumber'	

EXEC sp_834_GetInterchangeCtrlNumber 	@intEmployersID, 
										@intJobsID, 
										@varIsaID OUTPUT       
					
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	
SET	@varGsID = '1'
SET	@varStID = '0001'

IF	@intAuditMode IS NULL
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END

SET	@varBGN08 = ''
IF	@intAuditMode = 1
	SET	@varBGN08 = '4'
ELSE
	IF @intAuditMode = 0
		SET @varBGN08 = '2'
		

/*******************************
		ISA
*******************************/
SET @varLogMsg = '834 Header Mapping'		

EXEC @numIsaRecordID = sp_834_InsertISA	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varISA01 = '00', 
										@varISA02 = '          ', 
										@varISA03 = '00', 
										@varISA04 = '          ', 
										@varISA05 = '30', 
										@varISA06 = '01-0278678CPLM', 
										@varISA07 = '01', 
										@varISA08 = '049944143', 
										@varISA11 = 'U', 
										@varISA12 = '00401', 
										@varISA13 = @varIsaID, 
										@varISA14 = '0', 
										@varISA16 = '>'


/************************
	GS
************************/
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varGS01 = 'BE', 
										@varGS02 = '01-0278678', 
										@varGS03 = '049944143', 
										@varGS06 = @varGsID, 
										@varGS07 = 'X', 
										@varGS08 = '004010X095A1', 
										@numIsaRecordID = @numIsaRecordID, 
										@numParentRecordID = @numIsaRecordID
	

/***********************
	ST
***********************/
EXEC @numStRecordID = sp_834_InsertST	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varST02 = @varStID, 
										@numIsaRecordID = @numIsaRecordID, 
										@numGsRecordID = @numGsRecordID, 
										@numParentRecordID = @numGsRecordID


/*********************
	BGN
*********************/
EXEC sp_834_InsertBGN					@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varBGN01 = '00', 
										@varBGN08 = @varBGN08, 
										@intSendTimeCode = 1, 
										@numIsaRecordID = @numIsaRecordID, 
										@numGsRecordID = @numGsRecordID, 
										@numStRecordID = @numStRecordID, 
										@numParentRecordID = @numStRecordID
	

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState 		@intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		


/*********************
	REF
*********************/
/*
SET @varLogMsg = '834 Transaction Set Policy'	

EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
													@intLogLoadID, @intTestMode, 
													@varREF02 = '000000000000PM056110001', 
													@numIsaRecordID = @numIsaRecordID, 
													@numGsRecordID = @numGsRecordID, 
													@numStRecordID = @numStRecordID, 
													@numParentRecordID = @numStRecordID						

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg								
*/

													
/******************
	DTP - File Effective Date
******************/
/*
SET @varLogMsg = '834 File Effective Date'

DECLARE @varCurrentDate DateTime
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)

EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,
											@varDTP01		= '007',
											-- @varDTP03		= '20000101',
											@varDTP03		= @varCurrentDate,
											@numIsaRecordID 	= @numIsaRecordID, 
											@numGsRecordID 		= @numGsRecordID, 
											@numStRecordID 		= @numStRecordID, 
											@numParentRecordID 	= @numStRecordID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 	@varLogMsg							
*/


/*******************
	1000 A - Sponsor Name
*******************/
SET @varLogMsg = '834 Loop 1000 Mapping'

EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										'P5', 			--@varN101, 
										'Orion', 		--@varN102, 
										'ZZ', 			--@varN103, 
										'391099529', 	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
	
									
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										'IN', 			--@varN101, 
										'Humana',		--@varN102, 
										'FI',			--@varN103, 
										'610647538',	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
					

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
														'TV',						--@varN101, 
														'UNUMPROVIDENT CAMPUS',		--@varN102, 
														'FI',						--@varN103, 
														'01-0278678',				--@varN104, 
														@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg 						

							
/************************************************
	***************************************
		Insert the Dynamic Mapping Group 1
	***************************************
************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		834 Conversions
*************************************************************************/
SET @varLogMsg = '834 Conversions for Job'

EXEC sp_834_Conversion		@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	834 Field Conversions
*************************************************************************/
SET @varLogMsg = '834 Field Conversions'

EXEC sp_834_FieldConversion	@intEmployersID, @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Pre track changes Job Logic  (normally all custom logic done HERE)
		camOrgFieldsValues31
*************************************************************************/
SET @varLogMsg = '834 Pre Track Changes Job Logic'

UPDATE	DO
SET		[REF02_Reference_Ident] = car.[REF02Value]
FROM	DataOut834REF AS DO
		INNER JOIN PersonOrgValueCampus AS Org		ON	Org.[mapJobsID]			=	DO.[mapJobsID]
													AND	Org.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS COrg		ON	COrg.[EmployersID]		=	Org.[EmployersID]
													AND	COrg.[OrgFieldID]		=	Org.[OrgField5ID]
		INNER JOIN carOrionC01HumanaMedical AS car	ON	car.[OrgField5Value]	=	'N'
													AND	car.[OrgField5Value]	=	COrg.[OrgFieldValue]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[mapSegmentID] = 50
AND		car.[mapJobsID] = @intJobsID


UPDATE	DO
SET		[REF02_Reference_Ident] = car.[REF02Value]
FROM	DataOut834REF AS DO
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]			=	DO.[mapJobsID]
													AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonOrgValueCampus AS Org		ON	Org.[mapJobsID]			=	P.[mapJobsID]
													AND	Org.[PersonsID]			=	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS COrg		ON	COrg.[EmployersID]		=	Org.[EmployersID]
													AND	COrg.[OrgFieldID]		=	Org.[OrgField5ID]
		INNER JOIN carOrionC01HumanaMedical AS car	ON	car.[OrgField5Value]	!=	'N'
													AND	car.[State] 			IS	NULL
													AND	ISNULL(car.[OptionBAFFCode], '')	= '10 or 15'
													AND	car.[CoverageLevelID]	IS NULL
													AND	car.[OrgField5Value]	=	COrg.[OrgFieldValue]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[mapSegmentID] = 50
AND		DO.[REF02_Reference_Ident] IS NULL
AND		DO.[OptionBAFFCode] IN ('10', '15')
AND		car.[mapJobsID] = @intJobsID


UPDATE	DO
SET		[REF02_Reference_Ident] = car.[REF02Value]
FROM	DataOut834REF AS DO
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]			=	DO.[mapJobsID]
													AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonOrgValueCampus AS Org		ON	Org.[mapJobsID]			=	P.[mapJobsID]
													AND	Org.[PersonsID]			=	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS COrg		ON	COrg.[EmployersID]		=	Org.[EmployersID]
													AND	COrg.[OrgFieldID]		=	Org.[OrgField5ID]
		INNER JOIN carOrionC01HumanaMedical AS car	ON	car.[OrgField5Value]	!=	'N'
													AND	car.[State] 			IS	NULL
													AND	ISNULL(car.[OptionBAFFCode], '')	= '20 or 25'
													AND	ISNULL(car.[CoverageLevelID], '')	=	'15'
													AND	car.[OrgField5Value]	=	COrg.[OrgFieldValue]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[mapSegmentID] = 50
AND		DO.[REF02_Reference_Ident] IS NULL
AND		DO.[OptionBAFFCode] IN ('20', '25')
AND		DO.[CoverageLevelBAFFCode] = 15
AND		car.[mapJobsID] = @intJobsID


UPDATE	DO
SET		[REF02_Reference_Ident] = car.[REF02Value]
FROM	DataOut834REF AS DO
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]			=	DO.[mapJobsID]
													AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonOrgValueCampus AS Org		ON	Org.[mapJobsID]			=	P.[mapJobsID]
													AND	Org.[PersonsID]			=	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS COrg		ON	COrg.[EmployersID]		=	Org.[EmployersID]
													AND	COrg.[OrgFieldID]		=	Org.[OrgField5ID]
		INNER JOIN carOrionC01HumanaMedical AS car	ON	car.[OrgField5Value]	!=	'N'
													AND	car.[State] 			IS	NULL
													AND	ISNULL(car.[OptionBAFFCode], '')	= '20 or 25'
													AND	ISNULL(car.[CoverageLevelID], '')	=	'1 or 23'
													AND	car.[OrgField5Value]	=	COrg.[OrgFieldValue]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[mapSegmentID] = 50
AND		DO.[REF02_Reference_Ident] IS NULL
AND		DO.[OptionBAFFCode] IN ('20', '25')
AND		DO.[CoverageLevelBAFFCode] IN (1, 23)
AND		car.[mapJobsID] = @intJobsID


UPDATE	DO
SET		[REF02_Reference_Ident] = car.[REF02Value]
FROM	DataOut834REF AS DO
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]			=	DO.[mapJobsID]
													AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonOrgValueCampus AS Org		ON	Org.[mapJobsID]			=	P.[mapJobsID]
													AND	Org.[PersonsID]			=	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS COrg		ON	COrg.[EmployersID]		=	Org.[EmployersID]
													AND	COrg.[OrgFieldID]		=	Org.[OrgField5ID]
		INNER JOIN carOrionC01HumanaMedical AS car	ON	car.[OrgField5Value]	!=	'N'
													AND	ISNULL(car.[State], '')	=	'IL'
													AND	ISNULL(car.[State], '')	=	P.[State]
													AND	ISNULL(car.[OptionBAFFCode], '')	= 	'10 or 15'
													AND	car.[CoverageLevelID]	IS NULL
													AND	car.[OrgField5Value]	=	COrg.[OrgFieldValue]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[mapSegmentID] = 50
AND		DO.[REF02_Reference_Ident] IS NULL
AND		DO.[OptionBAFFCode] IN ('10', '15')
AND		car.[mapJobsID] = @intJobsID


UPDATE	DO
SET		[REF02_Reference_Ident] = car.[REF02Value]
FROM	DataOut834REF AS DO
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]			=	DO.[mapJobsID]
													AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonOrgValueCampus AS Org		ON	Org.[mapJobsID]			=	P.[mapJobsID]
													AND	Org.[PersonsID]			=	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS COrg		ON	COrg.[EmployersID]		=	Org.[EmployersID]
													AND	COrg.[OrgFieldID]		=	Org.[OrgField5ID]
		INNER JOIN carOrionC01HumanaMedical AS car	ON	car.[OrgField5Value]	!=	'N'
													AND	ISNULL(car.[State], '')	=	'IL'
													AND	ISNULL(car.[State], '')	=	P.[State]
													AND	ISNULL(car.[OptionBAFFCode], '')	= 	'20 or 25'
													AND	ISNULL(car.[CoverageLevelID], '')	=	'15'
													AND	car.[OrgField5Value]	=	COrg.[OrgFieldValue]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[mapSegmentID] = 50
AND		DO.[REF02_Reference_Ident] IS NULL
AND		DO.[OptionBAFFCode] IN ('20', '25')
AND		DO.[CoverageLevelBAFFCode] = 15
AND		car.[mapJobsID] = @intJobsID


UPDATE	DO
SET		[REF02_Reference_Ident] = car.[REF02Value]
FROM	DataOut834REF AS DO
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]			=	DO.[mapJobsID]
													AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonOrgValueCampus AS Org		ON	Org.[mapJobsID]			=	P.[mapJobsID]
													AND	Org.[PersonsID]			=	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS COrg		ON	COrg.[EmployersID]		=	Org.[EmployersID]
													AND	COrg.[OrgFieldID]		=	Org.[OrgField5ID]
		INNER JOIN carOrionC01HumanaMedical AS car	ON	car.[OrgField5Value]	!=	'N'
													AND	ISNULL(car.[State], '')	=	'IL'
													AND	ISNULL(car.[State], '')	=	P.[State]
													AND	ISNULL(car.[OptionBAFFCode], '')	= 	'20 or 25'
													AND	ISNULL(car.[CoverageLevelID], '')	=	'1 or 23'
													AND	car.[OrgField5Value]	=	COrg.[OrgFieldValue]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[mapSegmentID] = 50
AND		DO.[REF02_Reference_Ident] IS NULL
AND		DO.[OptionBAFFCode] IN ('20', '25')
AND		DO.[CoverageLevelBAFFCode] IN (1, 23)
AND		car.[mapJobsID] = @intJobsID


UPDATE	DO
SET		[REF02_Reference_Ident] = car.[REF02Value]
FROM	DataOut834REF AS DO
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]			=	DO.[mapJobsID]
													AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonOrgValueCampus AS Org		ON	Org.[mapJobsID]			=	P.[mapJobsID]
													AND	Org.[PersonsID]			=	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS COrg		ON	COrg.[EmployersID]		=	Org.[EmployersID]
													AND	COrg.[OrgFieldID]		=	Org.[OrgField5ID]
		INNER JOIN carOrionC01HumanaMedical AS car	ON	car.[OrgField5Value]	!=	'N'
													AND	ISNULL(car.[State], '')	=	'WI'
													AND	ISNULL(car.[State], '')	=	P.[State]
													AND	ISNULL(car.[OptionBAFFCode], '')	= 	'10 or 15'
													AND	car.[CoverageLevelID]	IS NULL
													AND	car.[OrgField5Value]	=	COrg.[OrgFieldValue]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[mapSegmentID] = 50
AND		DO.[REF02_Reference_Ident] IS NULL
AND		DO.[OptionBAFFCode] IN ('10', '15')
AND		car.[mapJobsID] = @intJobsID


UPDATE	DO
SET		[REF02_Reference_Ident] = car.[REF02Value]
FROM	DataOut834REF AS DO
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]			=	DO.[mapJobsID]
													AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonOrgValueCampus AS Org		ON	Org.[mapJobsID]			=	P.[mapJobsID]
													AND	Org.[PersonsID]			=	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS COrg		ON	COrg.[EmployersID]		=	Org.[EmployersID]
													AND	COrg.[OrgFieldID]		=	Org.[OrgField5ID]
		INNER JOIN carOrionC01HumanaMedical AS car	ON	car.[OrgField5Value]	!=	'N'
													AND	ISNULL(car.[State], '')	=	'WI'
													AND	ISNULL(car.[State], '')	=	P.[State]
													AND	ISNULL(car.[OptionBAFFCode], '')	= 	'20 or 25'
													AND	ISNULL(car.[CoverageLevelID], '')	=	'15'
													AND	car.[OrgField5Value]	=	COrg.[OrgFieldValue]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[mapSegmentID] = 50
AND		DO.[REF02_Reference_Ident] IS NULL
AND		DO.[OptionBAFFCode] IN ('20', '25')
AND		DO.[CoverageLevelBAFFCode] = 15
AND		car.[mapJobsID] = @intJobsID


UPDATE	DO
SET		[REF02_Reference_Ident] = car.[REF02Value]
FROM	DataOut834REF AS DO
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]			=	DO.[mapJobsID]
													AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonOrgValueCampus AS Org		ON	Org.[mapJobsID]			=	P.[mapJobsID]
													AND	Org.[PersonsID]			=	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS COrg		ON	COrg.[EmployersID]		=	Org.[EmployersID]
													AND	COrg.[OrgFieldID]		=	Org.[OrgField5ID]
		INNER JOIN carOrionC01HumanaMedical AS car	ON	car.[OrgField5Value]	!=	'N'
													AND	ISNULL(car.[State], '')	=	'WI'
													AND	ISNULL(car.[State], '')	=	P.[State]
													AND	ISNULL(car.[OptionBAFFCode], '')	= 	'20 or 25'
													AND	ISNULL(car.[CoverageLevelID], '')	=	'1 or 23'
													AND	car.[OrgField5Value]	=	COrg.[OrgFieldValue]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[mapSegmentID] = 50
AND		DO.[REF02_Reference_Ident] IS NULL
AND		DO.[OptionBAFFCode] IN ('20', '25')
AND		DO.[CoverageLevelBAFFCode] IN (1, 23)
AND		car.[mapJobsID] = @intJobsID


--TD #2590
UPDATE	DO
SET		[REF02_Reference_Ident] = car.[REF02Value]
FROM	DataOut834REF AS DO
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]			=	DO.[mapJobsID]
													AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonOrgValueCampus AS Org		ON	Org.[mapJobsID]			=	P.[mapJobsID]
													AND	Org.[PersonsID]			=	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS COrg		ON	COrg.[EmployersID]		=	Org.[EmployersID]
													AND	COrg.[OrgFieldID]		=	Org.[OrgField5ID]
		INNER JOIN carOrionC01HumanaMedical AS car	ON	car.[OrgField5Value]	!=	'N'
													AND	car.[State] 			IS	NULL
													AND	ISNULL(car.[OptionBAFFCode], '')	= '30 or 35'
													AND	ISNULL(car.[CoverageLevelID], '')	=	'1 or 23'
													AND	car.[OrgField5Value]	=	COrg.[OrgFieldValue]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[mapSegmentID] = 50
AND		DO.[REF02_Reference_Ident] IS NULL
AND		DO.[OptionBAFFCode] IN ('30', '35')
AND		DO.[CoverageLevelBAFFCode] IN (1, 23)
AND		car.[mapJobsID] = @intJobsID

--TD #2590
UPDATE	DO
SET		[REF02_Reference_Ident] = car.[REF02Value]
FROM	DataOut834REF AS DO
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]			=	DO.[mapJobsID]
													AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonOrgValueCampus AS Org		ON	Org.[mapJobsID]			=	P.[mapJobsID]
													AND	Org.[PersonsID]			=	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS COrg		ON	COrg.[EmployersID]		=	Org.[EmployersID]
													AND	COrg.[OrgFieldID]		=	Org.[OrgField5ID]
		INNER JOIN carOrionC01HumanaMedical AS car	ON	car.[OrgField5Value]	!=	'N'
													AND	car.[State] 			IS	NULL
													AND	ISNULL(car.[OptionBAFFCode], '')	= '30 or 35'
													AND	ISNULL(car.[CoverageLevelID], '')	=	'15'
													AND	car.[OrgField5Value]	=	COrg.[OrgFieldValue]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[mapSegmentID] = 50
AND		DO.[REF02_Reference_Ident] IS NULL
AND		DO.[OptionBAFFCode] IN ('30', '35')
AND		DO.[CoverageLevelBAFFCode] IN (15)
AND		car.[mapJobsID] = @intJobsID


--TD #2590
UPDATE	DO
SET		[REF02_Reference_Ident] = car.[REF02Value]
FROM	DataOut834REF AS DO
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]			=	DO.[mapJobsID]
													AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonOrgValueCampus AS Org		ON	Org.[mapJobsID]			=	P.[mapJobsID]
													AND	Org.[PersonsID]			=	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS COrg		ON	COrg.[EmployersID]		=	Org.[EmployersID]
													AND	COrg.[OrgFieldID]		=	Org.[OrgField5ID]
		INNER JOIN carOrionC01HumanaMedical AS car	ON	car.[OrgField5Value]	!=	'N'
													AND	ISNULL(car.[State], '')	=	'WI'
													AND	ISNULL(car.[State], '')	=	P.[State]
													AND	ISNULL(car.[OptionBAFFCode], '')	= '30 or 35'
													AND	ISNULL(car.[CoverageLevelID], '')	=	'1 or 23'
													AND	car.[OrgField5Value]	=	COrg.[OrgFieldValue]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[mapSegmentID] = 50
AND		DO.[REF02_Reference_Ident] IS NULL
AND		DO.[OptionBAFFCode] IN ('30', '35')
AND		DO.[CoverageLevelBAFFCode] IN (1, 23)
AND		car.[mapJobsID] = @intJobsID

--TD #2590
UPDATE	DO
SET		[REF02_Reference_Ident] = car.[REF02Value]
FROM	DataOut834REF AS DO
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]			=	DO.[mapJobsID]
													AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonOrgValueCampus AS Org		ON	Org.[mapJobsID]			=	P.[mapJobsID]
													AND	Org.[PersonsID]			=	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS COrg		ON	COrg.[EmployersID]		=	Org.[EmployersID]
													AND	COrg.[OrgFieldID]		=	Org.[OrgField5ID]
		INNER JOIN carOrionC01HumanaMedical AS car	ON	car.[OrgField5Value]	!=	'N'
													AND	ISNULL(car.[State], '')	=	'WI'
													AND	ISNULL(car.[State], '')	=	P.[State]
													AND	ISNULL(car.[OptionBAFFCode], '')	= '30 or 35'
													AND	ISNULL(car.[CoverageLevelID], '')	=	'15'
													AND	car.[OrgField5Value]	=	COrg.[OrgFieldValue]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[mapSegmentID] = 50
AND		DO.[REF02_Reference_Ident] IS NULL
AND		DO.[OptionBAFFCode] IN ('30', '35')
AND		DO.[CoverageLevelBAFFCode] IN (15)
AND		car.[mapJobsID] = @intJobsID



--TD #2590
UPDATE	DO
SET		[REF02_Reference_Ident] = car.[REF02Value]
FROM	DataOut834REF AS DO
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]			=	DO.[mapJobsID]
													AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonOrgValueCampus AS Org		ON	Org.[mapJobsID]			=	P.[mapJobsID]
													AND	Org.[PersonsID]			=	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS COrg		ON	COrg.[EmployersID]		=	Org.[EmployersID]
													AND	COrg.[OrgFieldID]		=	Org.[OrgField5ID]
		INNER JOIN carOrionC01HumanaMedical AS car	ON	car.[OrgField5Value]	!=	'N'
													AND	ISNULL(car.[State], '')	=	'IL'
													AND	ISNULL(car.[State], '')	=	P.[State]
													AND	ISNULL(car.[OptionBAFFCode], '')	= '30 or 35'
													AND	ISNULL(car.[CoverageLevelID], '')	=	'1 or 23'
													AND	car.[OrgField5Value]	=	COrg.[OrgFieldValue]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[mapSegmentID] = 50
AND		DO.[REF02_Reference_Ident] IS NULL
AND		DO.[OptionBAFFCode] IN ('30', '35')
AND		DO.[CoverageLevelBAFFCode] IN (1, 23)
AND		car.[mapJobsID] = @intJobsID

--TD #2590
UPDATE	DO
SET		[REF02_Reference_Ident] = car.[REF02Value]
FROM	DataOut834REF AS DO
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]			=	DO.[mapJobsID]
													AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonOrgValueCampus AS Org		ON	Org.[mapJobsID]			=	P.[mapJobsID]
													AND	Org.[PersonsID]			=	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS COrg		ON	COrg.[EmployersID]		=	Org.[EmployersID]
													AND	COrg.[OrgFieldID]		=	Org.[OrgField5ID]
		INNER JOIN carOrionC01HumanaMedical AS car	ON	car.[OrgField5Value]	!=	'N'
													AND	ISNULL(car.[State], '')	=	'IL'
													AND	ISNULL(car.[State], '')	=	P.[State]
													AND	ISNULL(car.[OptionBAFFCode], '')	= '30 or 35'
													AND	ISNULL(car.[CoverageLevelID], '')	=	'15'
													AND	car.[OrgField5Value]	=	COrg.[OrgFieldValue]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[mapSegmentID] = 50
AND		DO.[REF02_Reference_Ident] IS NULL
AND		DO.[OptionBAFFCode] IN ('30', '35')
AND		DO.[CoverageLevelBAFFCode] IN (15)
AND		car.[mapJobsID] = @intJobsID



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	834 Track Changes
*************************************************************************/
SET @varLogMsg = '834 Track Changes'	

EXEC sp_TrackChanges_834_Standard	@intEmployersID, @intJobsID, @intTestMode, @intLogLoadID, @intAuditMode
					

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg					


/*************************************************************************
	Post track changes Job Logic 
	(NOT STANDARD 834 Protocol!!!  DO NOT ADD CODE HERE UNLESS WE ARE DOING SPECIAL TC WORK)
*************************************************************************/
/*
SET @varLogMsg = '834 Pre Track Changes Job Logic'




IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
*/


/************************
	SE
************************/
SET @varLogMsg = '834 Trailer Records'

EXEC sp_834_InsertSE	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
						@varSE02 	= @varStID, 
						@numIsaRecordID = @numIsaRecordID, 
						@numGsRecordID 	= @numGsRecordID, 
						@numStRecordID 	= @numStRecordID, 
						@numParentRecordID = @numStRecordID--@numGsRecordID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

/************************
	GE
************************/
EXEC sp_834_InsertGE	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
						@varGE02 	= @varGsID, 
						@numIsaRecordID = @numIsaRecordID, 
						@numGsRecordID 	= @numGsRecordID, 
						@numParentRecordID = @numGsRecordID--@numIsaRecordID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

/************************
	IEA
************************/
EXEC sp_834_InsertIEA	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,
						@varIEA02 = @varIsaID,
						@numIsaRecordID = @numIsaRecordID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


/************************
Update the RecordID's (ParentRecordID)
************************/
SET @varLogMsg = '834 Update Linked RecordIDs'

EXEC sp_834_Update_Linked_RecordID	@intEmployersID, 
									@intJobsID, 
									8 --8 is the INS Loop

					
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		


/************************
Update the Count for SE
************************/
SET @varLogMsg = '834 Update Count for SE'
					
EXEC sp_834_UpdateCountForSE		@intEmployersID, 
									@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


RETURN


ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
	
	

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error There was a Problem with ' + @varLogMsg
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN