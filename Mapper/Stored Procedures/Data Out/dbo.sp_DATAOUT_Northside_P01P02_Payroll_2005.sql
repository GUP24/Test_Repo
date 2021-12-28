create procedure stage.sp_DATAOUT_Northside_P01P02_Payroll_2005
	(	
		@intEmployersID as int, 
		@intJobsID 		as int,
		@intFirstFeed	as int,
		@intSecondFeed	as int
	)

AS

/******************************************************************
Purpose :   This will Populate The DataOutNorthsideP01P02MedicalPayroll table

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Chris Richards	Created		11/11/2002
			Thuy Bui		Modified	11/06/2003
										Revise code regarding PTS flag and FSA for AE file
			Thuy Bui		Modified	12/30/2003
										Added "		WHERE	ProductPlanStartDate IS NOT NULL"
										so that it will not cause warning error
			Thuy Bui		Modified	01/05/2004
										Copy 2004 CAFE flag to Archive table
			Thuy Bui		Modified	01/09/2004
										Do not send FSA
			Thuy Bui		Modified	06/30/2004	Modified
										We should only pull the employees whose status = 14
			Thuy Bui		08/18/2004	Added code for version 2004.8
										If Deduction Code is being termed, Set to Coverage End Date
										Else set to the greater of 
											(Coverage Begin Date, Coverage Change Date, Coverage Cost Change Date and 1/1/2003)
			Thuy Bui		11/05/2004	Per Nuchada,
										Sorry I didn't realize that we are currently pulling only active, we will need 
										to add status 3 to the inclusion criteria. I will update the ISD to state 
										interface would include employees whose status = 1 or 3 (she meant 14 == active)
			Thuy Bui		11/08/2004	Per Nuchada,
										We'll no longer have option 4 for Medical NY. NISD will use option 8 instead
			Thuy Bui		11/10/2004	Per Nuchada
										Pam's answer is to round down. Please change the amount in supplife calculation 
										logic (for P02 ONLY) from $10.13 to $5.06 and rerun the test file. 
										The ISD has been updated.
			Thuy Bui		06/20/2005	2005.03
										Added mapJobRegistry KeyValue "SecondPayCycle = 35" for P02 Bi-Weekly
			R. Collins		07/18/2005	TD #4407
										Remove CoverageChangeDate from EffectiveDate logic.
			Thuy Bui		11/04/2005	TD #347, 348, 350
										Update OE Archive file with the DEDC-CAFÉ flag
										Introduced mapJobRegistry key "CopyDEDC_CAFEFromJob" to specify where the data
										for DEDC-CAFE field on archive table comes from
			Thuy Bui		09/28/2006	TD #1682
										Correct Supplemental Life deduction amount logic
										Andrew Perkins <aperkins>, 10/5/2006: Thuy:
										After much discussion with Pam and John, treat the 99 (Opt Out) like the Medical 
										Option 8. If someone has Option 99 on medical, set DEDC-AMT to the 
										PayPeriodCostPost
										Thanks!
			R. Collins		10/09/2006	TD #1682
										Added fix for P02/P03 Deduction amounts on Supp Life
										New registry Key "NISDPayrollSuppLifePreTaxDeductionFactor"
										multiply by this factor to correct PayTaxDeduction values
			Thuy Bui		11/27/2006	Use different set of table to calculate costs (NY vs CY)
*******************************************************************/

DECLARE	@intError					int
DECLARE	@varMessage					varchar(255)
DECLARE	@varSPName					varchar(50)
	
DECLARE	@varDedcFreq				varchar(255)
DECLARE	@varPayCycle				varchar(255)
DECLARE	@varFirstFeed				varchar(255)
DECLARE	@varSecondFeed				varchar(255)
DECLARE	@varAETerminationDate		varchar(255)
DECLARE	@varRoundDeductionAmount	varchar(255)
DECLARE	@iRoundDeductionAmount		int
DECLARE	@varRemoveDRecord			varchar(255)
DECLARE	@iRemoveDRecord				int
DECLARE	@varCopyCAFEFlag			varchar(255)
DECLARE	@iCopyCAFEFlag				int
DECLARE	@varDoNotSendFSA			varchar(255)
DECLARE	@iDoNotSendFSA				int
DECLARE	@vcCopyDEDC_CAFEFromJob		varchar(255)
DECLARE	@iCopyDEDC_CAFEFromJob		int

DECLARE	@dtProductPlanDate			datetime

DECLARE	@vcSuppLifeDedAmt			varchar(255)

DECLARE	@varPayCycle2				varchar(255)

DECLARE @varStoredProc				varchar(200)
DECLARE	@intLogLoadID				int
DECLARE @varLSPrefix				varchar(500)
DECLARE @SQL 						varchar(2000)
DECLARE @SQL1 						nvarchar(4000)
DECLARE @paramdef 					nvarchar(1000)

DECLARE @varSuppLifeFactor			varchar(255)
DECLARE @decSuppLifeFactor			decimal(18,2)

DECLARE	@iNextYearMode				int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET @intEmployersID 		= 24
	SET @intJobsID 				= 763
*/

SET NOCOUNT ON

SET @varStoredProc	= 'sp_DATAOUT_Northside_P01P02_Payroll_2005'

SELECT	@intLogLoadID = MAX(mapFileLoadLogID)
FROM	mapFileLoadLog
WHERE	mapJobsID = @intJobsID


SELECT	@iNextYearMode = CAST(ISNULL([NextYearMode], 0) AS int)
FROM	mapJobsPrefs
WHERE	[mapJobsID] = @intJobsID


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT


-- Delete the DataOutNorthsideP01P02MedicalPayroll Tables
DELETE
FROM	DataOutNorthsideP01P02MedicalPayroll
WHERE	mapJobsID = @intJobsID


EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'DEDC_FREQ', 				@varDedcFreq 				OUTPUT
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'PayCycle',  				@varPayCycle 				OUTPUT
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'AETerminationDate',  		@varAETerminationDate 		OUTPUT
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'RoundDeductionAmount',	@varRoundDeductionAmount 	OUTPUT
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'RemoveDRecord',			@varRemoveDRecord 			OUTPUT
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'CopyCAFEFlag',			@varCopyCAFEFlag 			OUTPUT
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'DoNotSendFSA',			@varDoNotSendFSA 			OUTPUT
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'SuppLifeDedAmt',			@vcSuppLifeDedAmt 			OUTPUT
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'SecondPayCycle',  		@varPayCycle2 				OUTPUT
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'CopyDEDC_CAFEFromJob',	@vcCopyDEDC_CAFEFromJob		OUTPUT


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_mapGetDBRegValue'


IF @varRoundDeductionAmount IS NULL OR @varRoundDeductionAmount = '0'
	SET @iRoundDeductionAmount = 0
ELSE
	SET @iRoundDeductionAmount = 1


IF @varRemoveDRecord IS NULL OR @varRemoveDRecord = '0'
	SET @iRemoveDRecord = 0
ELSE
	SET @iRemoveDRecord = 1


IF ISNULL(@varCopyCAFEFlag, '0') = '0'
	SET @iCopyCAFEFlag = 0
ELSE
	SET @iCopyCAFEFlag = 1


IF ISNULL(@varDoNotSendFSA, '0') = '0'
	SET @iDoNotSendFSA = 0
ELSE
	SET @iDoNotSendFSA = 1


--	Is this value, '10.13' correct?
SET	@vcSuppLifeDedAmt = ISNULL(@vcSuppLifeDedAmt, '10.13')


IF @vcCopyDEDC_CAFEFromJob IS NULL OR @vcCopyDEDC_CAFEFromJob = '0'
	SET @iCopyDEDC_CAFEFromJob = @intJobsID
ELSE
	SET @iCopyDEDC_CAFEFromJob = CAST(@vcCopyDEDC_CAFEFromJob AS int)


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Intialization'


/************************************************************
		Insert new PERSON Data 
************************************************************/
INSERT	INTO DataOutNorthsideP01P02MedicalPayroll
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[DED_REC_ID],
		[DEDC_STAFF_ID],
		[DEDC_FREQ],
		[DEDC_CODE],
		[DEDC_SEQ],
		[DEDC_AMT],
		[DEDC_REM],
		[DEDC_CAFE],
		[DEDC_CASE],
		[DEDC_CAUSE],
		[DEDC_VENDOR],
		[EFFECTIVE_DATE],
		[FILLER_13],
		[ProductsID],
		[ProductEmployerKey],
		[OptionsID],
		[OptionEmployerKey],
		[Volume],
		[CoverageLevelID],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[OrgField4EmployerKey],	
		[CoverageCostChangeDate],
		[ErrorFlag],	
		[ActionFlag]
		)
		(
		SELECT	DISTINCT
				P.[mapEmployersID],                                  		-- [mapEmployersID]
				P.[mapJobsID],                                       		-- [mapJobsID]
				P.[mapFileLoadLogID],                                		-- [mapFileLoadLogID]
				--[RecordID],                                        		-- [RecordID]
				P.[PersonsID],                                       		-- [PersonsID]
				P.[MapperID],                                 				-- [PersonsMapperID]
				NULL,                                						-- [DependentsMapperID]
				P.[MapperID],                                        		-- [MapperID]
				'C',                                                		-- [DED_REC_ID]
				P.SSN,                                               		-- [DEDC_STAFF_ID]
				@varDedcFreq,                                        		-- [DEDC_FREQ]
				PROD.EmployerKey,                                    		-- [DEDC_CODE]
				'',                                                			-- [DEDC_SEQ]
				[DEDC_AMT] = 
					CASE
						WHEN PROD.[EmployerKey] = '14' THEN NULL
						ELSE 
							CASE PROD.[TaxBasis]	
								WHEN 0 THEN PC.[PayPeriodCostPost] 
								WHEN 1 THEN PC.[PayPeriodCostPre] 
								WHEN 2 THEN PC.[PayPeriodCostPost] 
								ELSE (PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost])		
							END
					END,														-- [DEDC_AMT]
				'099',                                              		-- [DEDC_REM]
				NULL,                                               		-- [DEDC_CAFE]
				NULL,                                               		-- [DEDC_CASE]
				NULL,                                               		-- [DEDC_CAUSE]
				NULL,														-- [DEDC_VENDOR],
				PC.CoverageChangeDate,										-- [EFFECTIVE_DATE],
				NULL,														-- [FILLER_13],
				PC.ProductsID,                                      		-- [ProductsID]
				PROD.EmployerKey,                                   		-- [ProductEmployerKey]
				PC.OptionsID,                                       		-- [OptionsID]
				OPT.EmployerKey,                                    		-- [OptionEmployerKey]
				PC.Volume,                                          		-- [Volume]
				PC.eeCoverageLevelsID,										-- [CoverageLevelID],
				PC.CoverageBeginDate,										-- [CoverageBeginDate],
				PC.CoverageChangeDate,										-- [CoverageChangeDate],
				PC.CoverageEndDate,											-- [CoverageEndDate],
				ISNULL(Org4.[EmployerKey], 'N'),							-- [OrgField4EmployerKey],	
				PC.[CoverageCostChangeDate],								-- [CoverageCostChangeDate],
				NULL,                                        				-- [ErrorFlag]
				NULL                                        				-- [ActionFlag]
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL	ON 	CEL.[EmployersID]			=	P.[EmployersID]
														AND	CEL.EmployersLocationID 	= 	P.EmployersLocationID
				INNER JOIN PersonCoverage45 	AS PC 	ON 	PC.[mapJobsID]				=	P.[mapJobsID]
														AND	PC.[EmployersID]			=	P.[EmployersID]
														AND	PC.PersonsID 				= 	P.PersonsID
				INNER JOIN camProducts 			AS PROD	ON 	PROD.[EmployersID]			=	PC.[EmployersID]
														AND	PROD.ProductsID 			= 	PC.ProductsID
				INNER JOIN camOptions 			AS OPT	ON 	OPT.[EmployersID]			=	PC.[EmployersID]
														AND	OPT.ProductsID 				= 	PC.ProductsID
														AND OPT.OptionsID 				= 	PC.OptionsID
				INNER JOIN camPayCycle 			AS Pay	ON 	Pay.[EmployersID]			=	P.[EmployersID]
														AND	Pay.PayCycleID 				= 	P.PayCycleID
				INNER JOIN PersonOrgValue45		AS POrg	ON	POrg.[EmployersID]			=	P.[EmployersID]
														AND	POrg.[PersonsID] 			= 	P.[PersonsID]
				LEFT JOIN camOrgFieldsValues31 	AS Org4	ON 	Org4.[EmployersID]			=	POrg.[EmployersID]
														AND	Org4.[OrgFieldID] 			= 	POrg.[OrgField4ID]
		WHERE 	P.mapJobsID = @intJobsID
		AND		Pay.EmployerKey = @varPayCycle
		-- AND		OPT.OptOutFlag = 0
		-- TNB 20040630 CODECHANGE
		-- AND		P.[eePersonStatusID] = 14
		-- TNB 20041105 CODECHANGE
		AND		P.[eePersonStatusID] IN (3, 14)
		)


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'INSERT	INTO DataOutNorthsideP01P02MedicalPayroll Payroll1'


IF @varPayCycle2 IS NOT NULL
	BEGIN
		/************************************************************
				Insert new PERSON Data 
		************************************************************/
		INSERT	INTO DataOutNorthsideP01P02MedicalPayroll
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				--[RecordID],
				[PersonsID],
				[PersonsMapperID],
				[DependentsMapperID],
				[MapperID],
				[DED_REC_ID],
				[DEDC_STAFF_ID],
				[DEDC_FREQ],
				[DEDC_CODE],
				[DEDC_SEQ],
				[DEDC_AMT],
				[DEDC_REM],
				[DEDC_CAFE],
				[DEDC_CASE],
				[DEDC_CAUSE],
				[DEDC_VENDOR],
				[EFFECTIVE_DATE],
				[FILLER_13],
				[ProductsID],
				[ProductEmployerKey],
				[OptionsID],
				[OptionEmployerKey],
				[Volume],
				[CoverageLevelID],
				[CoverageBeginDate],
				[CoverageChangeDate],
				[CoverageEndDate],
				[OrgField4EmployerKey],	
				[CoverageCostChangeDate],
				[ErrorFlag],	
				[ActionFlag]
				)
				(
				SELECT	DISTINCT
						P.[mapEmployersID],                                  		-- [mapEmployersID]
						P.[mapJobsID],                                       		-- [mapJobsID]
						P.[mapFileLoadLogID],                                		-- [mapFileLoadLogID]
						--[RecordID],                                        		-- [RecordID]
						P.[PersonsID],                                       		-- [PersonsID]
						P.[MapperID],                                 				-- [PersonsMapperID]
						NULL,                                						-- [DependentsMapperID]
						P.[MapperID],                                        		-- [MapperID]
						'C',                                                		-- [DED_REC_ID]
						P.SSN,                                               		-- [DEDC_STAFF_ID]
						@varDedcFreq,                                        		-- [DEDC_FREQ]
						PROD.EmployerKey,                                    		-- [DEDC_CODE]
						'',                                                			-- [DEDC_SEQ]
						[DEDC_AMT] = 
							CASE
								WHEN PROD.[EmployerKey] = '14' THEN NULL
								ELSE 
									CASE PROD.[TaxBasis]	
										WHEN 0 THEN PC.[PayPeriodCostPost] 
										WHEN 1 THEN PC.[PayPeriodCostPre] 
										WHEN 2 THEN PC.[PayPeriodCostPost] 
										ELSE (PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost])		
									END
							END,														-- [DEDC_AMT]
						'099',                                              		-- [DEDC_REM]
						NULL,                                               		-- [DEDC_CAFE]
						NULL,                                               		-- [DEDC_CASE]
						NULL,                                               		-- [DEDC_CAUSE]
						NULL,														-- [DEDC_VENDOR],
						PC.CoverageChangeDate,										-- [EFFECTIVE_DATE],
						NULL,														-- [FILLER_13],
						PC.ProductsID,                                      		-- [ProductsID]
						PROD.EmployerKey,                                   		-- [ProductEmployerKey]
						PC.OptionsID,                                       		-- [OptionsID]
						OPT.EmployerKey,                                    		-- [OptionEmployerKey]
						PC.Volume,                                          		-- [Volume]
						PC.eeCoverageLevelsID,										-- [CoverageLevelID],
						PC.CoverageBeginDate,										-- [CoverageBeginDate],
						PC.CoverageChangeDate,										-- [CoverageChangeDate],
						PC.CoverageEndDate,											-- [CoverageEndDate],
						ISNULL(Org4.[EmployerKey], 'N'),							-- [OrgField4EmployerKey],	
						PC.[CoverageCostChangeDate],								-- [CoverageCostChangeDate],
						NULL,                                        				-- [ErrorFlag]
						NULL                                        				-- [ActionFlag]
				FROM 	Persons45 AS P
						INNER JOIN camEmployersLocation AS CEL	ON 	CEL.[EmployersID]			=	P.[EmployersID]
																AND	CEL.EmployersLocationID 	= 	P.EmployersLocationID
						INNER JOIN PersonCoverage45 	AS PC 	ON 	PC.[mapJobsID]				=	P.[mapJobsID]
																AND	PC.[EmployersID]			=	P.[EmployersID]
																AND	PC.PersonsID 				= 	P.PersonsID
						INNER JOIN camProducts 			AS PROD	ON 	PROD.[EmployersID]			=	PC.[EmployersID]
																AND	PROD.ProductsID 			= 	PC.ProductsID
						INNER JOIN camOptions 			AS OPT	ON 	OPT.[EmployersID]			=	PC.[EmployersID]
																AND	OPT.ProductsID 				= 	PC.ProductsID
																AND OPT.OptionsID 				= 	PC.OptionsID
						INNER JOIN camPayCycle 			AS Pay	ON 	Pay.[EmployersID]			=	P.[EmployersID]
																AND	Pay.PayCycleID 				= 	P.PayCycleID
						INNER JOIN PersonOrgValue45		AS POrg	ON	POrg.[EmployersID]			=	P.[EmployersID]
																AND	POrg.[PersonsID] 			= 	P.[PersonsID]
						LEFT JOIN camOrgFieldsValues31 	AS Org4	ON 	Org4.[EmployersID]			=	POrg.[EmployersID]
																AND	Org4.[OrgFieldID] 			= 	POrg.[OrgField4ID]
				WHERE 	P.mapJobsID = @intJobsID
				AND		Pay.EmployerKey = @varPayCycle2
				AND		P.[eePersonStatusID] IN (3, 14)
				)


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'INSERT	INTO DataOutNorthsideP01P02MedicalPayroll Payroll 2'


	END
	
	
INSERT	INTO DataOutNorthsideP01P02MedicalPayroll
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[DED_REC_ID],
		[DEDC_STAFF_ID],
		[DEDC_FREQ],
		[DEDC_CODE],
		[DEDC_SEQ],
		[DEDC_AMT],
		[DEDC_REM],
		[DEDC_CAFE],
		[DEDC_CASE],
		[DEDC_CAUSE],
		[DEDC_VENDOR],
		[EFFECTIVE_DATE],
		[FILLER_13],
		[ProductsID],
		[ProductEmployerKey],
		[OptionsID],
		[OptionEmployerKey],
		[Volume],
		[CoverageLevelID],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[OrgField4EmployerKey],	
		[CoverageCostChangeDate],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT	DISTINCT
				DO.[mapEmployersID],
				DO.[mapJobsID],
				DO.[mapFileLoadLogID],
				--[RecordID],
				DO.[PersonsID],
				DO.[PersonsMapperID],
				DO.[DependentsMapperID],
				DO.[MapperID],
				DO.[DED_REC_ID],
				DO.[DEDC_STAFF_ID],
				DO.[DEDC_FREQ],
				DO.[DEDC_CODE],
				'1',
--				(CAST(DO.[DEDC_AMT] as money) - 10.13),
--				CAST((CAST(DO.[DEDC_AMT] as money) - CAST(@vcSuppLifeDedAmt as money)) AS varchar),
				NULL,
				DO.[DEDC_REM],
				DO.[DEDC_CAFE],
				DO.[DEDC_CASE],
				DO.[DEDC_CAUSE],
				DO.[DEDC_VENDOR],
				DO.[EFFECTIVE_DATE],
				DO.[FILLER_13],
				DO.[ProductsID],
				DO.[ProductEmployerKey],
				DO.[OptionsID],
				DO.[OptionEmployerKey],
				DO.[Volume],
				DO.[CoverageLevelID],
				DO.[CoverageBeginDate],
				DO.[CoverageChangeDate],
				DO.[CoverageEndDate],
				DO.[OrgField4EmployerKey],	
				DO.[CoverageCostChangeDate],								-- [CoverageCostChangeDate],
				DO.[ErrorFlag],
				DO.[ActionFlag]
		FROM	DataOutNorthsideP01P02MedicalPayroll DO
				INNER JOIN DataOutNorthsideP01P02MedicalPayroll DO1 ON 	DO.mapJobsID 	= 	DO1.mapJobsID
																	AND DO.MapperID 	= 	DO1.MapperID

		WHERE	DO.mapJobsID = @intJobsID
		AND		DO.ProductEmployerKey = '14'
		AND		DO1.ProductEmployerKey = '1'
		-- TNB 20041108 CODECHANGE
		-- We'll no longer have option 4. NISD will use 8 instead
		-- AND		DO1.OptionEmployerKey != '4'
		AND		DO1.OptionEmployerKey != '8'
		AND		DO.Volume > 45000
		)


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'INSERT	INTO DataOutNorthsideP01P02MedicalPayroll Payroll Product 14 > 45000'


INSERT	INTO DataOutNorthsideP01P02MedicalPayroll(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[DED_REC_ID],
		[DEDC_STAFF_ID],
		[DEDC_FREQ],
		[DEDC_CODE],
		[DEDC_SEQ],
		[DEDC_AMT],
		[DEDC_REM],
		[DEDC_CAFE],
		[DEDC_CASE],
		[DEDC_CAUSE],
		[DEDC_VENDOR],
		[EFFECTIVE_DATE],
		[FILLER_13],
		[ProductsID],
		[ProductEmployerKey],
		[OptionsID],
		[OptionEmployerKey],
		[Volume],
		[CoverageLevelID],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[OrgField4EmployerKey],	
		[CoverageCostChangeDate],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT	DISTINCT
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				--[RecordID],
				[PersonsID],
				[PersonsMapperID],
				[DependentsMapperID],
				[MapperID],
				[DED_REC_ID],
				[DEDC_STAFF_ID],
				[DEDC_FREQ],
				'X',					--[DEDC_CODE]
				[DEDC_SEQ],
				NULL,					--[DEDC_AMT],
				[DEDC_REM],
				[DEDC_CAFE],
				[DEDC_CASE],
				[DEDC_CAUSE],
				[DEDC_VENDOR],
				[EFFECTIVE_DATE],
				[FILLER_13],
				[ProductsID],
				'X',					--[ProductEmployerKey],
				[OptionsID],
				[OptionEmployerKey],
				[Volume],
				[CoverageLevelID],
				[CoverageBeginDate],
				[CoverageChangeDate],
				[CoverageEndDate],
				[OrgField4EmployerKey],	
				[CoverageCostChangeDate],
				[ErrorFlag],
				[ActionFlag]
		FROM 	DataOutNorthsideP01P02MedicalPayroll
		WHERE 	mapJobsID = @intJobsID
		AND		ProductEmployerKey = '1'
		)


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'INSERT	INTO DataOutNorthsideP01P02MedicalPayroll Payroll Product 1 (X)'


--	Update the Ded Seq for Medical Option 4
UPDATE	DO
SET		[DEDC_SEQ] = '1'
FROM	DataOutNorthsideP01P02MedicalPayroll DO
		INNER JOIN DataOutNorthsideP01P02MedicalPayroll DO1 ON 	DO.mapJobsID 	= 	DO1.mapJobsID
															AND DO.MapperID 	= 	DO1.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ProductEmployerKey = '14'
AND		DO1.ProductEmployerKey = '1'
-- TNB 20041108 CODECHANGE
-- We'll no longer have option 4. NISD will use 8 instead
-- AND		DO1.OptionEmployerKey = '4'
AND		DO1.OptionEmployerKey = '8'


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update the Ded Seq for Medical Option 4'


-- Update the Cost for DedAmt fot Supp Life @vcSuppLifeDedAmt
/*
UPDATE	DO
-- SET		[DEDC_AMT] = '10.13'
SET		[DEDC_AMT] = @vcSuppLifeDedAmt
FROM	DataOutNorthsideP01P02MedicalPayroll DO
		INNER JOIN DataOutNorthsideP01P02MedicalPayroll DO1 ON 	DO.mapJobsID 	= 	DO1.mapJobsID
															AND DO.MapperID 	= 	DO1.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ProductEmployerKey = '14'
AND		DO1.ProductEmployerKey = '1'
-- TNB 20041108 CODECHANGE
-- We'll no longer have option 4. NISD will use 8 instead
-- AND		DO1.OptionEmployerKey != '4'
AND		DO1.OptionEmployerKey != '8'
-- AND		CAST(DO.[DEDC_AMT] as MONEY) > 10.13
AND		CAST(DO.[DEDC_AMT] as MONEY) > CAST(@vcSuppLifeDedAmt as MONEY)
AND		ISNULL(DO.[DEDC_SEQ], '') = ''
*/

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update the Cost for DedAmt fot Supp Life @vcSuppLifeDedAmt'


/*****************************
--	Update the DEDC Cafe
*****************************/
-- TNB 20041108 CODECHANGE
-- We'll no longer have option 4. NISD will use 8 instead
-- Update the Ones that have Product 14 to N where Med Opt = 4
-- Update the Ones that have Product 14 to N where Med Opt = 8
UPDATE	DO
SET		DEDC_CAFE = 'N'
FROM	DataOutNorthsideP01P02MedicalPayroll DO
		INNER JOIN DataOutNorthsideP01P02MedicalPayroll DO1 ON 	DO.mapJobsID 	= 	DO1.mapJobsID
															AND DO.MapperID 	= 	DO1.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ProductEmployerKey = '14'
AND		DO1.ProductEmployerKey = '1'
-- TNB 20041108 CODECHANGE
-- We'll no longer have option 4. NISD will use 8 instead
-- AND		DO1.OptionEmployerKey = '4'
AND		DO1.OptionEmployerKey = '8'


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update the DEDC Cafe'


-- TNB 20041108 CODECHANGE
-- We'll no longer have option 4. NISD will use 8 instead
-- Update the Ones that have Product 14 to Y where Med Opt != 4
-- Update the Ones that have Product 14 to Y where Med Opt != 8
UPDATE	DO
SET		DEDC_CAFE = 'Y'
FROM	DataOutNorthsideP01P02MedicalPayroll DO
		INNER JOIN DataOutNorthsideP01P02MedicalPayroll DO1 ON 	DO.mapJobsID 	= 	DO1.mapJobsID
															AND DO.MapperID 	= 	DO1.MapperID
		INNER JOIN DataOutNorthsideP01P02MedicalPayroll DO2 ON 	DO.mapJobsID	= 	DO2.mapJobsID
															AND DO.MapperID 	= 	DO2.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ProductEmployerKey = '14'
AND		ISNULL(DO.DEDC_SEQ, '') = ''
AND		DO1.ProductEmployerKey = '1'
-- TNB 20041108 CODECHANGE
-- We'll no longer have option 4. NISD will use 8 instead
-- AND		DO1.OptionEmployerKey != '4'
AND		DO1.OptionEmployerKey != '8'
AND		DO2.ProductEmployerKey = '56'
AND		DO2.OptionEmployerKey = '1'


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'We will no longer have option 4. NISD will use 8 instead'


--Set all NULL Cafe to Y if the Have Product 56 Option 1
UPDATE	DO
SET		DEDC_CAFE = 'Y'
FROM	DataOutNorthsideP01P02MedicalPayroll DO
		INNER JOIN DataOutNorthsideP01P02MedicalPayroll DO1 ON 	DO.mapJobsID 	= 	DO1.mapJobsID
															AND DO.MapperID 	= 	DO1.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ProductEmployerKey IN ('1','2','3','19','20')
AND		DO1.ProductEmployerKey = '56'
AND		DO1.OptionEmployerKey = '1'


--Set everyone else to N
IF	@intFirstFeed = 1 OR @intSecondFeed = 1
	BEGIN
		-- TNB 12/17/2003
		/*
		UPDATE	DO
		SET		DEDC_CAFE = NULL
		FROM	DataOutNorthsideP01P02MedicalPayroll DO
		WHERE	mapJobsID = @intJobsID
		AND		DEDC_CAFE IS NULL
		*/
		UPDATE	DO
		SET		DEDC_CAFE = 'N'
		FROM	DataOutNorthsideP01P02MedicalPayroll DO
		WHERE	mapJobsID = @intJobsID
		AND		DEDC_CAFE IS NULL
	END
ELSE
	BEGIN
		UPDATE	DO
		SET		DEDC_CAFE = 'N'
		FROM	DataOutNorthsideP01P02MedicalPayroll DO
		WHERE	mapJobsID = @intJobsID
		AND		DEDC_CAFE IS NULL
	END

/******************************************
		Error the Products that we aren't Sending
******************************************/
UPDATE	DataOutNorthsideP01P02MedicalPayroll
SET		ErrorFlag = 1
WHERE	mapJobsID = @intJobsID
AND		ProductEmployerKey IN ('13','24','26','29','56')


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Error the Products that we are not Sending'


/******************************************
		Don't send the Records that have Opted Out
******************************************/
UPDATE	DO
SET		ErrorFlag = 2
FROM	DataOutNorthsideP01P02MedicalPayroll DO
		INNER JOIN camOptions OPT 	ON 	DO.OptionsID 	= 	OPT.OptionsID
									AND DO.ProductsID 	= 	OPT.ProductsID
WHERE	DO.mapJobsID = @intJobsID
AND		OPT.OptOutFlag = 1


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Do not send the Records that have Opted Out'


/******************************************
		Update Records that have Termd
		If an employee is terming coverages, then send a D for the deduction code
******************************************/
UPDATE	DataOutNorthsideP01P02MedicalPayroll
SET		DED_REC_ID = 'D',
		EFFECTIVE_DATE = CoverageEndDate
WHERE	mapJobsID = @intJobsID
AND		CoverageEndDate IS NOT NULL


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update Records that have Termd'


/******************************************
		Update the Data to show 1/1/2003 for the Dates
******************************************/
UPDATE	DataOutNorthsideP01P02MedicalPayroll
SET		EFFECTIVE_DATE = '1/1/2003'
WHERE	mapJobsID = @intJobsID
AND		CAST(EFFECTIVE_DATE as datetime) < '1/1/2003'


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update the Data to show 1/1/2003 for the Dates'


/******************************************
		Thuy, the effective date needs to be equal or greater than 1/1/2004. 
		Please put in the logic: the effective date set to greater between 1/1/2004 
		and the coverage change date (are you currently set effective date to coverage change date?)
******************************************/
SET	@dtProductPlanDate = 
	(
		SELECT	MAX(ProductPlanStartDate)
		FROM	camProducts
		WHERE	ProductPlanStartDate IS NOT NULL
	)

UPDATE	DO
/*
SET		[EFFECTIVE_DATE] = [dbo].[mapMaxDate](
												CAST([EFFECTIVE_DATE] AS datetime), 
												@dtProductPlanDate)
*/
SET		[EFFECTIVE_DATE] = [dbo].[mapMaxDate](	
												[dbo].[mapMaxDate](
																	CAST([CoverageBeginDate] AS datetime), 
																	CAST([CoverageChangeDate] AS datetime)
-- Removed per TD #4407												CAST([CoverageCostChangeDate] AS datetime)
																	),
												@dtProductPlanDate
												)
FROM	DataOutNorthsideP01P02MedicalPayroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[DED_REC_ID] != 'D'


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'the effective date set to greater between 1/1/2004 and the coverage change date'


/*****************************
		DEDC_AMT for Product ID = 1
*****************************/
IF @iRoundDeductionAmount = 1
	BEGIN
		UPDATE	DO
		SET		[DEDC_AMT] = 
					CASE
						WHEN CAST(RIGHT([DEDC_AMT], 1) AS int) % 2 > 0 THEN CAST(((CAST([DEDC_AMT] AS decimal(18, 5)) - 0.01) / 2) AS varchar)
						ELSE CAST(CAST([DEDC_AMT] AS decimal(18, 2)) / 2 AS varchar)
					END
		FROM	DataOutNorthsideP01P02MedicalPayroll AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ProductEmployerKey] = '1'


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Round DEDC_AMT for Product ID = 1'
	END


/*****************************
--	This is the First Feed
*****************************/
IF	@intFirstFeed = 1 OR @intSecondFeed = 1
	BEGIN
		--	Don't send Opt Out OR HCR / DCR
		UPDATE	DO
		SET		ErrorFlag = 3
		FROM	DataOutNorthsideP01P02MedicalPayroll DO
		WHERE	mapJobsID = @intJobsID
		AND		ProductEmployerKey IN ('19', '20')


		--Don't send DEDC_CAFE
		/*
		UPDATE	DataOutNorthsideP01P02MedicalPayroll
		SET		DEDC_CAFE = NULL
		WHERE	mapJobsID = @intJobsID
		*/
		
		-- TNB 12/17/2003
		-- Use DEDC_CAFE from 2003
		/*
		UPDATE	DO
		SET		[DEDC_CAFE] =  ADO.[DEDC_CAFE]
		FROM	DataOutNorthsideP01P02MedicalPayroll AS DO
				INNER JOIN ArchiveDataOutNorthsideP01P02MedicalPayroll AS ADO
					ON	ADO.[mapJobsID] 			= DO.[mapJobsID]
					AND	ADO.[MapperID]				= DO.[MapperID]
					AND	ADO.[ProductEmployerKey] 	= DO.[ProductEmployerKey]
					AND	ISNULL(ADO.[DEDC_SEQ], '') 	= ISNULL(DO.[DEDC_SEQ], '')
		WHERE	DO.[mapJobsID] = @intJobsID
		*/
		
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Do not send Opt Out OR HCR / DCR'


		IF @iRemoveDRecord = 1
			BEGIN
				-- To remove the "D" record, please put the logic to error out the record 
				-- that has the termination date prior or equal to 1/1/2004.
				UPDATE	DO
				SET		[ErrorFlag] =  7
				FROM	DataOutNorthsideP01P02MedicalPayroll AS DO
				WHERE	DO.[mapJobsID] = @intJobsID
				AND		CAST([CoverageEndDate] AS datetime) <= CAST(@varAETerminationDate AS datetime)


				EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'To remove the "D" record'
			END
	END


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END


/*****************************
		iCopyCAFEFlag
*****************************/
IF @iCopyCAFEFlag = 1
	BEGIN
		UPDATE	DO
		SET		[DEDC_CAFE] =  ADO.[DEDC_CAFE]
		FROM	DataOutNorthsideP01P02MedicalPayroll AS DO
				INNER JOIN ArchiveDataOutNorthsideP01P02MedicalPayroll AS ADO
					ON	ADO.[mapJobsID] 			= 	@iCopyDEDC_CAFEFromJob
					AND	ADO.[MapperID]				= 	DO.[MapperID]
					AND	ADO.[ProductEmployerKey] 	= 	DO.[ProductEmployerKey]
					AND	ISNULL(ADO.[DEDC_SEQ], '') 	= 	ISNULL(DO.[DEDC_SEQ], '')
		WHERE	DO.[mapJobsID] = @intJobsID


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'iCopyCAFEFlag'
	END


/*****************************
		iDoNotSendFSA
*****************************/
IF @iDoNotSendFSA = 1
	BEGIN
		UPDATE	DO
		SET		[ErrorFlag] = 11
		FROM	DataOutNorthsideP01P02MedicalPayroll DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ProductEmployerKey] IN ('19', '20')


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'iDoNotSendFSA'
	END


/*****************************
		PreTax deduction will be determined by the following equation:  
		(45000/RatePer) * Rate = PreTax Deduction Value
		
		Blank	PreTax Deduction Value
		1		PayPeriodCostPost - (PreTax Deduction Value)
		
		select 	fc.*,
				fv.*
		from 	formulavaluescosts fc
				inner join formulavalues fv on fc.formulavaluesid	=	fv.formulavaluesid
		where 	fv.productsid=310
*****************************/
DECLARE	@decRatePer			decimal(18, 8)
DECLARE	@decRate			decimal(18, 8)

IF @iNextYearMode = 1
	SET @SQL =  
		'
		SELECT	
				@decRatePer 		= 	fc.[RatePer],
				@decRate 			= 	fc.[EmployeeCost]
		FROM	' + @varLSPrefix + '[NextYearFormulaValCosts] AS fc
				INNER JOIN ' + @varLSPrefix + '[NextYearFormulaValues] AS fv	ON	fc.[FormulaValuesID]	=	fv.[FormulaValuesID]
				INNER JOIN ' + @varLSPrefix + '[Employers] AS E					ON	E.[EmployerKey]			=	' + CAST(@intEmployersID AS varchar) + '
				INNER JOIN ' + @varLSPrefix + '[NextYearProducts] AS PROD		ON	PROD.[EmployersID]		=	E.[EmployersID]
																				AND	PROD.[ProductsID]		=	fv.[ProductsID]
		WHERE	PROD.[EmployerKey] = ''14''
		'
ELSE
	SET @SQL =  
		'
		SELECT	
				@decRatePer 		= 	fc.[RatePer],
				@decRate 			= 	fc.[EmployeeCost]
		FROM	' + @varLSPrefix + '[FormulaValuesCosts] AS fc
				INNER JOIN ' + @varLSPrefix + '[FormulaValues] AS fv	ON	fc.[FormulaValuesID]	=	fv.[FormulaValuesID]
				INNER JOIN ' + @varLSPrefix + '[Employers] AS E			ON	E.[EmployerKey]			=	' + CAST(@intEmployersID AS varchar) + '
				INNER JOIN ' + @varLSPrefix + '[Products] AS PROD		ON	PROD.[EmployersID]		=	E.[EmployersID]
																		AND	PROD.[ProductsID]		=	fv.[ProductsID]
		WHERE	PROD.[EmployerKey] = ''14''
		'

Set @SQL1 = N'' + ltrim(@SQL)+ ''

Set @paramdef = N' @decRatePer decimal(18, 8) OUTPUT, @decRate decimal(18, 8) OUTPUT'

Exec sp_executesql @SQL1, @paramdef, @decRatePer OUTPUT, @decRate OUTPUT


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_executesql to get Rate & RatePer'


/*********************
	TD #1682 - RWC
	Added Factor to correct Deduction amounts for P02 / P03 interfaces
**********************/


EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'NISDPayrollSuppLifePreTaxDeductionFactor', @varSuppLifeFactor OUTPUT

SET		@decSuppLifeFactor	= Cast(ISNULL(@varSuppLifeFactor,1) as Decimal(18,2))

UPDATE	DO
SET		[DEDC_AMT] = 
			CASE
				WHEN ISNULL(DO.[DEDC_SEQ], '') = '1' THEN CAST(	PC14.[PayPeriodCostPost] - 
																CAST(((45000 / @decRatePer) * @decRate * @decSuppLifeFactor) AS decimal(18, 2))
																AS decimal(18, 2)
																)
				ELSE 
					CASE
						WHEN CAST( ISNULL(DO.[Volume], 0) AS decimal(18, 2) ) > CAST(45000 AS decimal(18, 2)) 
								THEN CAST(((45000 / @decRatePer) * @decRate * @decSuppLifeFactor) AS decimal(18, 2))
						ELSE PC14.[PayPeriodCostPost]
					END
			END
FROM	DataOutNorthsideP01P02MedicalPayroll AS DO
		INNER JOIN PersonCoverageCampus AS PC1	ON	PC1.[mapJobsID]		=	DO.[mapJobsID]
												AND	PC1.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD1			ON	PROD1.[EmployersID]	=	PC1.[EmployersID]
												AND	PROD1.[ProductsID]	=	PC1.[ProductsID]
												AND	PROD1.[EmployerKey]	=	'1'
		INNER JOIN camOptions AS OPT1			ON	OPT1.[EmployersID]	=	PC1.[EmployersID]
												AND	OPT1.[ProductsID]	=	PC1.[ProductsID]
												AND	OPT1.[OptionsID]		=	PC1.[OptionsID]
												AND	OPT1.[EmployerKey]	IN	('6', '7', '9')
		INNER JOIN PersonCoverageCampus AS PC14	ON	PC14.[mapJobsID]		=	DO.[mapJobsID]
												AND	PC14.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD14		ON	PROD14.[EmployersID]	=	PC14.[EmployersID]
												AND	PROD14.[ProductsID]		=	PC14.[ProductsID]
												AND	PROD14.[EmployerKey]	=	DO.[ProductEmployerKey]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductEmployerKey] = '14'


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set DEDC_AMT value base on Rate & RatePer, Medical 6,7,9'


UPDATE	DO
SET		[DEDC_AMT] = PC14.[PayPeriodCostPost]
FROM	DataOutNorthsideP01P02MedicalPayroll AS DO
		INNER JOIN PersonCoverageCampus AS PC1	ON	PC1.[mapJobsID]		=	DO.[mapJobsID]
												AND	PC1.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD1			ON	PROD1.[EmployersID]	=	PC1.[EmployersID]
												AND	PROD1.[ProductsID]	=	PC1.[ProductsID]
												AND	PROD1.[EmployerKey]	=	'1'
		INNER JOIN camOptions AS OPT1			ON	OPT1.[EmployersID]	=	PC1.[EmployersID]
												AND	OPT1.[ProductsID]	=	PC1.[ProductsID]
												AND	OPT1.[OptionsID]		=	PC1.[OptionsID]
												AND	OPT1.[EmployerKey]		IN	('8', '99')
		INNER JOIN PersonCoverageCampus AS PC14	ON	PC14.[mapJobsID]		=	DO.[mapJobsID]
												AND	PC14.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD14		ON	PROD14.[EmployersID]	=	PC14.[EmployersID]
												AND	PROD14.[ProductsID]		=	PC14.[ProductsID]
												AND	PROD14.[EmployerKey]	=	DO.[ProductEmployerKey]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductEmployerKey] = '14'


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set DEDC_AMT value base on Rate & RatePer, Medical 8'


UPDATE	DO
SET		[ErrorFlag] = 12
FROM	DataOutNorthsideP01P02MedicalPayroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[DEDC_AMT], 0.0) < cast('0.0' as decimal(18, 2))


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set ErrorFlag for DEDC_AMT < 0'


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the DataOutNorthsideP01P02MedicalPayroll Extract.'
			WHEN 2 THEN 'Error There was a Problem Update FSA coverage data.'
			WHEN 3 THEN 'Error There was a Problem Update Dependent FSA coverage data.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
