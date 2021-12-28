CREATE PROCEDURE [Stage].[sp_JobLogic_Euro_C19_COBRA_BenefitOne_Participants]
		(
				@intEmployersID  as int,   
				@intJobsID    as int,  
				@intLogLoadID  as int,  
				@intTestMode  as int,  
				@intAuditMode  as int,  
				@intTrackChanges  as int  
		)


AS


/******************************************************************
Purpose :	This Proc will run Job specific logic for the COBRA Participant
			data feed from Euro to Benefit One

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		07/18/2007	TD #2381 (BAEDI) and ITG #58326

History:	Richard W Collins		09/05/2007	TD #2485 (BAEDI) and ITG #62383		
			Added additional coding for FSA Product mapping Carrier codes per Carrier request
			
			Anthony Bowman			05/20/2008	TD #3007 Euro C19 Benefit One Cobra update
			Null out Carrier code '3BOS'

			Anthony Bowman			01/09/2009	TD #3360 Euro RSCG C19 Benefit One Cobra Participants
			Update mapping to accommodate office mergers.
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 45
SET		@intJobsID 			= 1073
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Euro_C19_COBRA_BenefitOne_Participants] 		@intEmployersID, 
																		@intJobsID,
																		@intLogLoadID,
																		@intTestMode,
																		@intAuditMode,
																		@intTrackChanges
												
												
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 45
	SET		@intJobsID 			= 1073
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Euro_C19_COBRA_BenefitOne_Participants'
/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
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
		Additional Mapping (if any)
*************************************************************************/

-- Update EmployerID to From OrgField5 using carEuroBRIFSA conversion table

EXEC sp_br_Euro_EmployerID @intJobsID, 'DataOutEuroC19COBRAParticipants', 'Division'



/*************************************************************************
	Medical Coverage - Employee
*************************************************************************/
SET @varLogMsg = 'Update Fields for Medical Coverage - Employee'
		
UPDATE	DO
SET		[MedicalCoverageCode]	=	PDCC.[eeCoverageLevelsID],
		[ProductBAFFCode1] 		= 	PROD.[EmployerKey],
		[OptionBAFFCode1] 		= 	OPT.[EmployerKey],
		[TableRecordIDMed] 		= 	PDCC.[TableRecordID]
FROM	DataOutEuroC19COBRAParticipants DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		IS NULL
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'1'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[EmployerKey]		!=	'99'
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	Medical Coverage - Dependents
*************************************************************************/
SET @varLogMsg = 'Update Fields for Medical Coverage - Dependents'
		
UPDATE	DO
SET		[MedicalCoverageCode]	=	PDCC.[eeCoverageLevelsID],
		[ProductBAFFCode1] 		= 	PROD.[EmployerKey],
		[OptionBAFFCode1] 		= 	OPT.[EmployerKey],
		[TableRecordIDMed] 		= 	PDCC.[TableRecordID]
FROM	DataOutEuroC19COBRAParticipants DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN Dependents50 D
			ON	D.[mapJobsID]			=	P.[mapJobsID]
			AND	D.[PersonsID]			=	P.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		=	DO.[DependentsID]
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'1'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[EmployerKey]		!=	'99'
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	Dental Coverage -- Employees
*************************************************************************/
SET @varLogMsg = 'Update Fields for Dental Coverage - Employees'
		
UPDATE	DO
SET		[DentalCoverageCode]	=	PDCC.[eeCoverageLevelsID],
		[ProductBAFFCode2] 		= 	PROD.[EmployerKey],
		[OptionBAFFCode2] 		= 	OPT.[EmployerKey],
		[TableRecordIDDent] 	= 	PDCC.[TableRecordID]
FROM	DataOutEuroC19COBRAParticipants DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		IS NULL
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'2'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[EmployerKey]		!=	'99'
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	Dental Coverage  -- Dependents
*************************************************************************/
SET @varLogMsg = 'Update Fields for Dental Coverage - Dependents'
		
UPDATE	DO
SET		[DentalCoverageCode]	=	PDCC.[eeCoverageLevelsID],
		[ProductBAFFCode2] 		= 	PROD.[EmployerKey],
		[OptionBAFFCode2] 		= 	OPT.[EmployerKey],
		[TableRecordIDDent] 	= 	PDCC.[TableRecordID]
FROM	DataOutEuroC19COBRAParticipants DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN Dependents50 D
			ON	D.[mapJobsID]			=	P.[mapJobsID]
			AND	D.[PersonsID]			=	P.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		=	DO.[DependentsID]
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'2'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[EmployerKey]		!=	'99'
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	Vision Coverage - Employees
*************************************************************************/
SET @varLogMsg = 'Update Fields for Vision Coverage - Employees'
		
UPDATE	DO
SET		[VisionCoverageCode]	=	PDCC.[eeCoverageLevelsID],
		[ProductBAFFCode3] 		= 	PROD.[EmployerKey],
		[OptionBAFFCode3] 		= 	OPT.[EmployerKey],
		[TableRecordIDVis] 		= 	PDCC.[TableRecordID]
FROM	DataOutEuroC19COBRAParticipants DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		IS NULL
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'3'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[EmployerKey]		!=	'99'
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	Vision Coverage - Dependents
*************************************************************************/
SET @varLogMsg = 'Update Fields for Vision Coverage - Dependents'
		
UPDATE	DO
SET		[VisionCoverageCode]	=	PDCC.[eeCoverageLevelsID],
		[ProductBAFFCode3] 		= 	PROD.[EmployerKey],
		[OptionBAFFCode3] 		= 	OPT.[EmployerKey],
		[TableRecordIDVis] 		= 	PDCC.[TableRecordID]
FROM	DataOutEuroC19COBRAParticipants DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN Dependents50 D
			ON	D.[mapJobsID]			=	P.[mapJobsID]
			AND	D.[PersonsID]			=	P.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		=	DO.[DependentsID]
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'3'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[EmployerKey]		!=	'99'
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	FSA Coverage
*************************************************************************/
SET @varLogMsg = 'Update Fields for FSA Coverage'
		
UPDATE	DO
SET		[MedicalFSAAmount]		=	PC.[MonthlyCostPre],
		[ProductBAFFCode19] 	= 	PROD.[EmployerKey],
		[OptionBAFFCode19] 		= 	OPT.[EmployerKey],
		[TableRecordIDFSA] 		= 	PDCC.[TableRecordID]
FROM	DataOutEuroC19COBRAParticipants DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		IS NULL
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'19'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[EmployerKey]		!=	'99'
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	FSA Coverage
*************************************************************************/
SET @varLogMsg = 'Update Fields for FSA Coverage'
		
UPDATE	DO
SET		[MedicalFSAAmount]		=	PC.[MonthlyCostPre],
		[ProductBAFFCode19] 	= 	PROD.[EmployerKey],
		[OptionBAFFCode19] 		= 	OPT.[EmployerKey],
		[TableRecordIDFSA] 		= 	PDCC.[TableRecordID]
FROM	DataOutEuroC19COBRAParticipants DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		IS NULL
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'19'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[EmployerKey]		!=	'99'
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/*************************************************************************
	EAP Coverage
*************************************************************************/
SET @varLogMsg = 'Update Fields for EAP Coverage'
		
UPDATE	DO
SET		[EAP]					=	'Y',
		[ProductBAFFCode29] 	= 	PROD.[EmployerKey],
		[OptionBAFFCode29] 		= 	OPT.[EmployerKey],
		[TableRecordIDEAP] 		= 	PDCC.[TableRecordID]
FROM	DataOutEuroC19COBRAParticipants DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		IS NULL
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'29'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/*************************************************************************
	MedicalCarrierID Update
*************************************************************************/

SET @varLogMsg = 'Update MedicalCarrierID for Medical Coverage'

UPDATE 	DO
SET    	[MedicalCarrierID]   =      car.[CarrierCode]
FROM  	DataOutEuroC19COBRAParticipants AS DO
			INNER JOIN carEuroBenefitOnePlanID AS car  
				ON  	car.[ProductBAFFCode]      =      DO.[ProductBAFFCode1]
				AND 	car.[OptionBAFFCode]       =      DO.[OptionBAFFCode1]  
WHERE DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/*************************************************************************
	DentalCarrierID Update
*************************************************************************/

SET @varLogMsg = 'Update DentalCarrierID for Dental Coverage'
 
UPDATE 	DO
SET    	[DentalCarrierID]   =      car.[CarrierCode]
FROM  	DataOutEuroC19COBRAParticipants AS DO
			INNER JOIN carEuroBenefitOnePlanID AS car  
				ON  	car.[ProductBAFFCode]      =      DO.[ProductBAFFCode2]
				AND 	car.[OptionBAFFCode]       =      DO.[OptionBAFFCode2]  
WHERE DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

/*************************************************************************
	VisionCarrierID Update
*************************************************************************/

SET @varLogMsg = 'Update VisionCarrierID for Vision Coverage'

UPDATE 	DO
SET    	[VisionCarrierID]   =      car.[CarrierCode]
FROM  	DataOutEuroC19COBRAParticipants AS DO
			INNER JOIN carEuroBenefitOnePlanID AS car  
				ON  	car.[ProductBAFFCode]      =      DO.[ProductBAFFCode3]
				AND 	car.[OptionBAFFCode]       =      DO.[OptionBAFFCode3]  
WHERE DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		 
	
	
/*************************************************************************
	MedicalFSACarrierID Update
	TD #2485 - Modified CASE WHEN to include new mapping
*************************************************************************/
/*****************************************************************************
	TD #3360 - Modified OrgField5 mappings and also changed the mappings from
	MDFSA...Whatever to MFSA...whatever except for 8DIR it stayed MDFSA2
*****************************************************************************/
SET @varLogMsg = 'Update MedicalFSACarrierID for FSA Coverage'
 
UPDATE 	DO
SET    	[MedicalFSACarrierID]   =    
			CASE 
				WHEN DO.[OrgField5] = '5HAV' 	THEN 'MFSA1' 
				WHEN DO.[OrgField5] = '11AB' 	THEN 'MFSA3'
				WHEN DO.[OrgField5] = '1NY' 	THEN 'MFSA17'
				WHEN DO.[OrgField5] = '1SF' 	THEN 'MFSA18'
				WHEN DO.[OrgField5] = '2WW' 	THEN 'MFSA20'
				WHEN DO.[OrgField5] = '8INT' 	THEN 'MFSA10'
				WHEN DO.[OrgField5] = '1LAT' 	THEN 'MFSA14'
				WHEN DO.[OrgField5] = '3BOS' 	THEN null --'MDFSA4'  TD #3007 - Anthony Bowman
				WHEN DO.[OrgField5] = '3COR' 	THEN 'MFSA4'
				WHEN DO.[OrgField5] = '3NY' 	THEN 'MFSA4'
				WHEN DO.[OrgField5] = '3WC' 	THEN 'MFSA4'
				WHEN DO.[OrgField5] = '3WB' 	THEN 'MFSA12'
				WHEN DO.[OrgField5] = '4CHI' 	THEN 'MFSA15'
				WHEN DO.[OrgField5] = '4COR' 	THEN 'MFSA15'
				WHEN DO.[OrgField5] = '4DC' 	THEN 'MFSA15'
				WHEN DO.[OrgField5] = '4NY' 	THEN 'MFSA15'
				WHEN DO.[OrgField5] = '4PIT' 	THEN 'MFSA15'
				WHEN DO.[OrgField5] = '4SF' 	THEN 'MFSA15'
				WHEN DO.[OrgField5] = '7CHI' 	THEN 'MFSA13'
				WHEN DO.[OrgField5] = '74DC' 	THEN 'MFSA13' -- TD #3360 - Anthony
				WHEN DO.[OrgField5] = '7RIC' 	THEN 'MFSA11'
				WHEN DO.[OrgField5] = '9RET' 	THEN 'MFSA19'
				WHEN DO.[OrgField5] = '8DIR'	THEN 'MDFSA2' 
				WHEN DO.[OrgField5] = '91PR'	THEN 'MFSA15' 
				WHEN DO.[OrgField5] = '9ADR'	THEN 'MFSA15' 
				WHEN DO.[OrgField5] = '9BST'	THEN 'MFSA15' 
				WHEN DO.[OrgField5] = '9CHE'	THEN 'MFSA15' 
				WHEN DO.[OrgField5] = '9ERL'	THEN 'MFSA15' 
				WHEN DO.[OrgField5] = '9GEN'	THEN 'MFSA15' 
				WHEN DO.[OrgField5] = '9INT'	THEN 'MFSA15' 
				WHEN DO.[OrgField5] = '9LIF'	THEN 'MFSA15' 
				WHEN DO.[OrgField5] = '9LMP'	THEN 'MFSA15' 
				WHEN DO.[OrgField5] = '9MAN'	THEN 'MFSA15' 
				WHEN DO.[OrgField5] = '9MED'	THEN 'MFSA15' 
				WHEN DO.[OrgField5] = '9MEE'	THEN 'MFSA15' 
				WHEN DO.[OrgField5] = '9MET'	THEN 'MFSA15' 
				WHEN DO.[OrgField5] = '9MTN'	THEN 'MFSA15' 
				WHEN DO.[OrgField5] = '92PR'	THEN 'MFSA15' 
				WHEN DO.[OrgField5] = '93PR'	THEN 'MFSA15' 
				WHEN DO.[OrgField5] = '6NRS'	THEN 'MFSA21' 
				WHEN DO.[OrgField5] = '3ASL'	THEN 'MFSA6' 
				WHEN DO.[OrgField5] = '7IMP'	THEN 'MFSA9' 
				WHEN DO.[OrgField5] = '3BLT'	THEN 'MFSA7' 
				WHEN DO.[OrgField5] = '8POR'	THEN 'MFSA5' 
				
			END
FROM  	DataOutEuroC19COBRAParticipants AS DO
			INNER JOIN carEuroBenefitOnePlanID AS car  
				ON  	car.[ProductBAFFCode]      =      DO.[ProductBAFFCode19]
				AND 	car.[OptionBAFFCode]       =      DO.[OptionBAFFCode19] 
WHERE 	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		 
 





/*******************************************************************************************************
	
	
		REMOVE DEPENDENTS FROM Participants File SECTION
	
	
********************************************************************************************************/






/*************************************************************************
	Remove Children medical records from Dependent events  if Spouse has COBRA
*************************************************************************/
SET @varLogMsg = 'Remove Children medical records from Dependent events if Spouse has COBRA'

UPDATE	DOChild	
SET		[MedicalCarrierID]		=	NULL,
		[MedicalCoverageCode]	=	NULL,
		[TableRecordIDMed]		=	NULL
FROM	DataOutEuroC19COBRAParticipants DOChild
		INNER JOIN DataOutEuroC19COBRAParticipants DOSpouse
			ON 	DOSpouse.[mapJobsID] 			= 	DOChild.[mapJobsID]
			AND	DOSpouse.[PersonsID]			=	DOChild.[PersonsID]
			AND	DOSpouse.[IsSubscriber]			=	DOChild.[IsSubscriber]
			AND	DOSpouse.[ProductBAFFCode1]		=	DOChild.[ProductBAFFCode1]
			AND	DOSpouse.[OptionBAFFCode1]		=	DOChild.[OptionBAFFCode1]
			AND	DOSpouse.[eeDependentRelationID] in (2,8)
			AND	DOChild.[eeDependentRelationID] not in (2,8)
WHERE	DOSpouse.[mapJobsID] = @intJobsID
AND		DOSpouse.[IsSubscriber] = 0
AND		DOSpouse.[eeEventsID] in (11,16)
AND		DOSpouse.[ProductBAFFCode1] IS NOT NULL
AND		DOChild.[ProductBAFFCode1] IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		 


/*************************************************************************
	Remove Children Dental records from Dependent events if Spouse has COBRA
*************************************************************************/
SET @varLogMsg = 'Remove Children Dental records from Dependent events if Spouse has COBRA'

UPDATE	DOChild
SET		[DentalCarrierID]		=	NULL,
		[DentalCoverageCode]	=	NULL,
		[TableRecordIDDent]		=	NULL
FROM	DataOutEuroC19COBRAParticipants DOChild
		INNER JOIN DataOutEuroC19COBRAParticipants DOSpouse
			ON 	DOSpouse.[mapJobsID] 			= 	DOChild.[mapJobsID]
			AND	DOSpouse.[PersonsID]			=	DOChild.[PersonsID]
			AND	DOSpouse.[IsSubscriber]			=	DOChild.[IsSubscriber]
			AND	DOSpouse.[ProductBAFFCode2]		=	DOChild.[ProductBAFFCode2]
			AND	DOSpouse.[OptionBAFFCode2]		=	DOChild.[OptionBAFFCode2]
			AND	DOSpouse.[eeDependentRelationID] in (2,8)
			AND	DOChild.[eeDependentRelationID] not in (2,8)
WHERE	DOSpouse.[mapJobsID] = @intJobsID
AND		DOSpouse.[IsSubscriber] = 0
AND		DOSpouse.[eeEventsID] in (11,16)
AND		DOSpouse.[ProductBAFFCode2] IS NOT NULL
AND		DOChild.[ProductBAFFCode2] IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		 


/*************************************************************************
	Remove Children Vision records from Dependent events if Spouse has COBRA
*************************************************************************/
SET @varLogMsg = 'Remove Children Vision records from Dependent events if Spouse has COBRA'

UPDATE	DOChild
SET		[VisionCarrierID]		=	NULL,
		[VisionCoverageCode]	=	NULL,
		[TableRecordIDVis]		=	NULL
FROM	DataOutEuroC19COBRAParticipants DOChild
		INNER JOIN DataOutEuroC19COBRAParticipants DOSpouse
			ON 	DOSpouse.[mapJobsID] 			= 	DOChild.[mapJobsID]
			AND	DOSpouse.[PersonsID]			=	DOChild.[PersonsID]
			AND	DOSpouse.[IsSubscriber]			=	DOChild.[IsSubscriber]
			AND	DOSpouse.[ProductBAFFCode3]		=	DOChild.[ProductBAFFCode3]
			AND	DOSpouse.[OptionBAFFCode3]		=	DOChild.[OptionBAFFCode3]
			AND	DOSpouse.[eeDependentRelationID] in (2,8)
			AND	DOChild.[eeDependentRelationID] not in (2,8)
WHERE	DOSpouse.[mapJobsID] = @intJobsID
AND		DOSpouse.[IsSubscriber] = 0
AND		DOSpouse.[eeEventsID] in (11,16)
AND		DOSpouse.[ProductBAFFCode3] IS NOT NULL
AND		DOChild.[ProductBAFFCode3] IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		 


/*************************************************************************
	Remove Children FSA records from Dependent events if Spouse has COBRA
*************************************************************************/
SET @varLogMsg = 'Remove Children FSA records from Dependent events if Spouse has COBRA'

UPDATE	DOChild
SET		[MedicalFSACarrierID]	=	NULL,
		[MedicalFSAAmount]		=	NULL,
		[TableRecordIDFSA]		=	NULL
FROM	DataOutEuroC19COBRAParticipants DOChild
		INNER JOIN DataOutEuroC19COBRAParticipants DOSpouse
			ON 	DOSpouse.[mapJobsID] 			= 	DOChild.[mapJobsID]
			AND	DOSpouse.[PersonsID]			=	DOChild.[PersonsID]
			AND	DOSpouse.[IsSubscriber]			=	DOChild.[IsSubscriber]
			AND	DOSpouse.[ProductBAFFCode19]	=	DOChild.[ProductBAFFCode19]
			AND	DOSpouse.[OptionBAFFCode19]		=	DOChild.[OptionBAFFCode19]
			AND	DOSpouse.[eeDependentRelationID] in (2,8)
			AND	DOChild.[eeDependentRelationID] not in (2,8)
WHERE	DOSpouse.[mapJobsID] = @intJobsID
AND		DOSpouse.[IsSubscriber] = 0
AND		DOSpouse.[eeEventsID] in (11,16)
AND		DOSpouse.[ProductBAFFCode19] IS NOT NULL
AND		DOChild.[ProductBAFFCode19] IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		 


/*************************************************************************
	Remove Children EAP records from Dependent events if Spouse has COBRA
*************************************************************************/
SET @varLogMsg = 'Remove Children EAP records from Dependent events if Spouse has COBRA'

UPDATE	DOChild
SET		[EAP]	=	NULL,
		[MedicalFSAAmount]		=	NULL,
		[TableRecordIDEAP]		=	NULL
FROM	DataOutEuroC19COBRAParticipants DOChild
		INNER JOIN DataOutEuroC19COBRAParticipants DOSpouse
			ON 	DOSpouse.[mapJobsID] 			= 	DOChild.[mapJobsID]
			AND	DOSpouse.[PersonsID]			=	DOChild.[PersonsID]
			AND	DOSpouse.[IsSubscriber]			=	DOChild.[IsSubscriber]
			AND	DOSpouse.[ProductBAFFCode29]	=	DOChild.[ProductBAFFCode29]
			AND	DOSpouse.[OptionBAFFCode29]		=	DOChild.[OptionBAFFCode29]
			AND	DOSpouse.[eeDependentRelationID] in (2,8)
			AND	DOChild.[eeDependentRelationID] not in (2,8)
WHERE	DOSpouse.[mapJobsID] = @intJobsID
AND		DOSpouse.[IsSubscriber] = 0
AND		DOSpouse.[eeEventsID] in (11,16)
AND		DOSpouse.[ProductBAFFCode29] IS NOT NULL
AND		DOChild.[ProductBAFFCode29] IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		 


/*************************************************************************
	Error records with no TableRecordIDs
*************************************************************************/
SET @varLogMsg = 'Error records with no TableRecordIDs'

UPDATE	DOChild
SET		[ErrorFlag]		= '1'
FROM	DataOutEuroC19COBRAParticipants DOChild
WHERE	DOChild.[mapJobsID] 		= @intJobsID
AND		DOChild.[TableRecordIDMed] 	IS NULL
AND		DOChild.[TableRecordIDDent] IS NULL
AND		DOChild.[TableRecordIDVis] 	IS NULL
AND		DOChild.[TableRecordIDFSA] 	IS NULL
AND		DOChild.[TableRecordIDEAP]	IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		 



/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID



								
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC19COBRAParticipants', 'DateofBirth', 		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC19COBRAParticipants', 'QualificationDate',101





IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/***********************************************************
		UPDATE THE CAMPUS with People that have been sent to COBRA
		Do Not Update the Campus if We are in TEST MODE
***********************************************************/

/**********************************************************************************************	
		Update COBRA Flags in Campus by Population of mapExecuteStatements table
		if we are not running in TEST mode
**********************************************************************************************/
IF(@intTestMode = 0)
	BEGIN
		SET @varLogMsg = 'Set COBRA Flags Logic'
	
		EXEC sp_br_UpdateCOBRAFlags	@intEmployersID,
									@intJobsID,
									@varDOTableName 				= 'DataOutEuroC19COBRAParticipants',
									@intCOBRAProducts 				= 5, -- # of COBRA Products
									@varAryCOBRARecordIDFieldNames 	= 'TableRecordIDMed,TableRecordIDDent,TableRecordIDVis,TableRecordIDFSA,TableRecordIDEAP',
									@varErrorFlagFieldName 			= 'ErrorFlag'
	


		
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
		
	END
	
	
/*************************************************************************
	 HEADER / TRAILER
*************************************************************************/
/*
SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

*/


RETURN


ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
	
	

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
			
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	RAISERROR(@varMessage, 16, 1)

	RETURN