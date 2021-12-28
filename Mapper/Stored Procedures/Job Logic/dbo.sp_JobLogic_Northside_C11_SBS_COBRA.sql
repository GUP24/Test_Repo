CREATE PROCEDURE [STAGE].[sp_JobLogic_Northside_C11_SBS_COBRA]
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
Purpose :	This Proc will run Job specific logic for the COBRA data feed from
			Northside to SBS

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Hung Bui			10/23/2002

History:	Hung Bui			10/23/2002	Created

			Thuy Bui			07/09/2004	Added FAST_FORWARD to cursor creation

			Thuy Bui			06/28/2005	Added mapJobsID to join
			
			Richard W Collins	05/09/2006	TD #1324 (BAEDI) and ITG #38250
											Added code for new Set COBRA Flags Stored procedure
											Updated call to archive data using sp_br_ArchiveDataOut_COBRA
											
			Richard W Collins	07/24/2006	TD #922 (BAEDI) 
											Removed call to ZeroPad
											
			Anthony Bowman		04/09/2008	TD #2921 (BAEDI) and ITG #75942
											Added new conversion logic to account for medical plans changes
											
			Gopala				09/17/2008	Removed EmployersID reference due to performance.
			
			Gopala				01/27/2009	Added New Medical Plans.
										
				
											

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 24
SET		@intJobsID 			= 253
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Northside_C11_SBS_COBRA] 	@intEmployersID, 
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

	SET 	@intEmployersID		= 24
	SET		@intJobsID 			= 253
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Northside_C11_SBS_COBRA'
/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/


exec sp_DATAOUT_Northside_C11_SBS_COBRA	@intEmployersID, 
										@intJobsID,
										@intLogLoadID

						
SET @varLogMsg = 'DataOut Stored Procedure - sp_DATAOUT_Northside_C11_SBS_COBRA'
						
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRASubscriber'
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRADependent'


SET @varLogMsg = 'Conversions'
								
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
Custom CONVERSIONs for TD #2921
*************************************************************************/

UPDATE	DO
SET		[MedicalPlan] 	=		CASE when PROD.EmployerKey = '1'
                                    AND OPT.[EmployerKey] = '16' THEN 'Humana CF1000 ChoiceCare'
                                when PROD.EmployerKey = '1'
                                    AND OPT.[EmployerKey] = '17' THEN 'Humana PPO 500 ChoiceCare'
                                when PROD.EmployerKey = '1'
                                    AND OPT.[EmployerKey] = '18' THEN 'Humana PPO 300 ChoiceCare'
                                when PROD.EmployerKey = '72'
                                    AND OPT.[EmployerKey] = '14' THEN 'Humana CF 1000 ChoiceCare Network'
                                when PROD.EmployerKey = '72'
                                    AND OPT.[EmployerKey] = '16' THEN 'Humana PPO 500 ChoiceCare Network'
                                when PROD.EmployerKey = '72'
                                    AND OPT.[EmployerKey] = '18' THEN 'Humana PPO 300 ChoiceCare Network'  
                                when PROD.EmployerKey IN ('1','72')
                                    AND OPT.[EmployerKey] = '10' THEN 'Humana CF1000' 
                                when PROD.EmployerKey IN ('1','72')
                                    AND OPT.[EmployerKey] = '11' THEN 'Humana PPO 300' 
                                when PROD.EmployerKey IN ('1','72')
                                    AND OPT.[EmployerKey] = '12' THEN 'Humana PPO 500' 
                                when PROD.EmployerKey IN ('1','72')
                                    AND OPT.[EmployerKey] = '13' THEN 'Humana HMO' 
                                when PROD.EmployerKey IN ('1','72')
--TD# 3380                                
                                    AND OPT.[EmployerKey] = '20' THEN 'Humana CF 1500' 
                                when PROD.EmployerKey IN ('1','72')
                                    AND OPT.[EmployerKey] = '22' THEN 'Humana CF 1500 ChoiceCare' 
                                when PROD.EmployerKey IN ('1','72')
                                    AND OPT.[EmployerKey] = '24' THEN 'HDHP' 
                                when PROD.EmployerKey IN ('1','72')
                                    AND OPT.[EmployerKey] = '26' THEN 'HDHP ChoiceCare' 
                                END                                 
FROM 	DataOutNorthsideC11COBRASubscriber AS DO
		INNER JOIN Persons45 AS P						ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
														AND	P.[MapperID] 				= 	DO.[PersonsMapperID]
		INNER JOIN camEmployersLocation AS CEL 			
														ON	CEL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
														
														AND	PDCC.PersonsID 				= 	P.PersonsID
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														
														AND PC.PersonsID 				= 	PDCC.PersonsID
														AND	PC.ProductsID 				= 	PDCC.ProductsID
														AND PC.OptionsID 				= 	PDCC.OptionsID
		INNER JOIN camProducts AS PROD					
														ON	PROD.ProductsID 			= 	PC.ProductsID
		INNER JOIN camOptions AS OPT					
														ON	OPT.[ProductsID] 			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
		INNER JOIN cameeCoverageLevels AS CL			ON 	CL.[eeCoverageLevelsID] 	= 	PC.[eeCoverageLevelsID]
WHERE 	P.mapJobsID 			= 	@intJobsID
AND		CEL.[LocationFlag] 		= 	0
AND		PDCC.DependentsID 		IS 	NULL
AND		PC.CoverageBeginDate 	!= 	PDCC.CoverageEndDate
AND		(CAST(PROD.EmployerKey AS int) IN (1, 72))								-- 1	==	Medical
																				-- 72	==	Retiree Medical


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
End Custom CONVERSIONs for TD #2921
*************************************************************************/

/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRASubscriber', 	'HireDate', 				999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRASubscriber', 	'DateOfBirth', 				999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRASubscriber', 	'EventDate', 				999

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRASubscriber', 	'MedicalProductStartDate', 	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRASubscriber', 	'MedicalCoverageEndDate', 	999

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRASubscriber', 	'DentalProductStartDate', 	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRASubscriber', 	'DentalCoverageEndDate', 	999

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRASubscriber', 	'VisionProductStartDate', 	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRASubscriber', 	'VisionCoverageEndDate', 	999

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRADependent', 	'DateOfBirth', 				999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRADependent', 	'EventDate', 				999

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRADependent', 	'MedicalProductStartDate', 	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRADependent', 	'MedicalCoverageEndDate', 	999

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRADependent', 	'DentalProductStartDate', 	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRADependent', 	'DentalCoverageEndDate', 	999

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRADependent', 	'VisionProductStartDate', 	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRADependent', 	'VisionCoverageEndDate', 	999


-- SSN fields
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRASubscriber', 	'SSN'

exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRADependent', 	'EmployeeSSN'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRADependent', 	'SSN'

EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRASubscriber', 'PayPeriodCost', 20, 1



SET @varLogMsg = 'Business Rules'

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
/************************************************************
	TD #1324
	SET COBRA flags in CAMPUS
************************************************************/
IF @intTestMode = 0
	BEGIN
		-- Mark Participant Records in Campus
		EXEC sp_br_UpdateCOBRAFlags	@intEmployersID,
									@intJobsID,
									@varDOTableName 				= 'DataOutNorthsideC11COBRASubscriber',
									@intCOBRAProducts 				= 4,
									@varAryCOBRARecordIDFieldNames 	= 'TableRecordIDMedical,TableRecordIDDental,TableRecordIDVision,TableRecordIDFSA',
									@varErrorFlagFieldName 			= 'ErrorFlag'
		
		-- Mark Dependent Records in Campus
		EXEC sp_br_UpdateCOBRAFlags	@intEmployersID,
									@intJobsID,
									@varDOTableName 				= 'DataOutNorthsideC11COBRADependent',
									@intCOBRAProducts 				= 4,
									@varAryCOBRARecordIDFieldNames 	= 'TableRecordIDMedical,TableRecordIDDental,TableRecordIDVision,TableRecordIDFSA',
									@varErrorFlagFieldName 			= 'ErrorFlag'

	END
	
	
	
	
/*************************************************************************
	HEADER / TRAILER 
*************************************************************************/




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