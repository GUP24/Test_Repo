CREATE PROCEDURE stage.sp_DATAOUT_Northside_P01P02_Payroll
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFirstFeed		as int,
										@intSecondFeed		as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutBelcanC05FSAMedicalMutual table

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
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@varDedcFreq			varchar(255)
DECLARE	@varPayCycle			varchar(255)
DECLARE	@varFirstFeed			varchar(255)
DECLARE	@varSecondFeed			varchar(255)
DECLARE	@varAETerminationDate	varchar(255)
DECLARE	@varRoundDeductionAmount	varchar(255)
DECLARE	@iRoundDeductionAmount	int
DECLARE	@varRemoveDRecord		varchar(255)
DECLARE	@iRemoveDRecord			int
DECLARE	@varCopyCAFEFlag		varchar(255)
DECLARE	@iCopyCAFEFlag			int
DECLARE	@varDoNotSendFSA		varchar(255)
DECLARE	@iDoNotSendFSA			int

DECLARE	@dtProductPlanDate		datetime

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 24
	SET @intJobsID 				= 263
*/

SET NOCOUNT ON

-- Delete the DataOutBelcanC05FSAMedicalMutual Tables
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


/************************************************************
-- Insert new PERSON Data 
************************************************************/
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
				[DEDC_AMT] = CASE PROD.[TaxBasis]	
					WHEN 0 THEN PC.[PayPeriodCostPost] 
					WHEN 1 THEN PC.[PayPeriodCostPre] 
					WHEN 2 THEN PC.[PayPeriodCostPost] 
					ELSE (PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost])		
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
				INNER JOIN camEmployersLocation AS CEL	ON 	CEL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN PersonCoverage45 	AS PC 	ON 	PC.PersonsID = P.PersonsID
				INNER JOIN camProducts 			AS PROD	ON 	PROD.ProductsID = PC.ProductsID
				INNER JOIN camOptions 			AS OPT	ON 	OPT.ProductsID = PC.ProductsID
														AND OPT.OptionsID = PC.OptionsID
				INNER JOIN camPayCycle 			AS Pay	ON 	Pay.PayCycleID = P.PayCycleID
				INNER JOIN PersonOrgValue45		AS POrg	ON	POrg.[PersonsID] = P.[PersonsID]
				LEFT JOIN camOrgFieldsValues31 	AS Org4	ON 	Org4.[OrgFieldID] = POrg.[OrgField4ID]
		WHERE 	P.mapJobsID = @intJobsID
		AND		Pay.EmployerKey = @varPayCycle
		-- AND		OPT.OptOutFlag = 0
		-- TNB 20040630 CODECHANGE
		AND		P.[eePersonStatusID] = 14
		)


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
				(CAST(DO.[DEDC_AMT] as money) - 10.13),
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
				INNER JOIN DataOutNorthsideP01P02MedicalPayroll DO1 ON DO.mapJobsID = DO1.mapJobsID
																AND DO.MapperID = DO1.MapperID

		WHERE	DO.mapJobsID = @intJobsID
		AND		DO.ProductEmployerKey = '14'
		AND		DO1.ProductEmployerKey = '1'
		AND		DO1.OptionEmployerKey != '4'
		AND		DO.Volume > 45000
		)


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


--Update the Ded Seq for Medical Option 4
UPDATE	DO
SET		[DEDC_SEQ] = '1'
FROM	DataOutNorthsideP01P02MedicalPayroll DO
		INNER JOIN DataOutNorthsideP01P02MedicalPayroll DO1 ON 	DO.mapJobsID = DO1.mapJobsID
															AND DO.MapperID = DO1.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ProductEmployerKey = '14'
AND		DO1.ProductEmployerKey = '1'
AND		DO1.OptionEmployerKey = '4'


--Update the Cost for DedAmt fot Supp Life
UPDATE	DO
SET		[DEDC_AMT] = '10.13'
FROM	DataOutNorthsideP01P02MedicalPayroll DO
		INNER JOIN DataOutNorthsideP01P02MedicalPayroll DO1 ON 	DO.mapJobsID = DO1.mapJobsID
															AND DO.MapperID = DO1.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ProductEmployerKey = '14'
AND		DO1.ProductEmployerKey = '1'
AND		DO1.OptionEmployerKey != '4'
AND		CAST(DO.[DEDC_AMT] as MONEY) > 10.13
AND		ISNULL(DO.[DEDC_SEQ],'') = ''


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/*****************************
--Update the DEDC Cafe
*****************************/
--Update the Ones that have Product 14 to N where Med Opt = 4
UPDATE	DO
SET		DEDC_CAFE = 'N'
FROM	DataOutNorthsideP01P02MedicalPayroll DO
		INNER JOIN DataOutNorthsideP01P02MedicalPayroll DO1 ON 	DO.mapJobsID = DO1.mapJobsID
															AND DO.MapperID = DO1.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ProductEmployerKey = '14'
AND		DO1.ProductEmployerKey = '1'
AND		DO1.OptionEmployerKey = '4'


--Update the Ones that have Product 14 to Y where Med Opt != 4
UPDATE	DO
SET		DEDC_CAFE = 'Y'
FROM	DataOutNorthsideP01P02MedicalPayroll DO
		INNER JOIN DataOutNorthsideP01P02MedicalPayroll DO1 ON 	DO.mapJobsID = DO1.mapJobsID
															AND DO.MapperID = DO1.MapperID
		INNER JOIN DataOutNorthsideP01P02MedicalPayroll DO2 ON 	DO.mapJobsID = DO2.mapJobsID
															AND DO.MapperID = DO2.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ProductEmployerKey = '14'
AND		ISNULL(DO.DEDC_SEQ,'') = ''
AND		DO1.ProductEmployerKey = '1'
AND		DO1.OptionEmployerKey != '4'
AND		DO2.ProductEmployerKey = '56'
AND		DO2.OptionEmployerKey = '1'


--Set all NULL Cafe to Y if the Have Product 56 Option 1
UPDATE	DO
SET		DEDC_CAFE = 'Y'
FROM	DataOutNorthsideP01P02MedicalPayroll DO
		INNER JOIN DataOutNorthsideP01P02MedicalPayroll DO1 ON 	DO.mapJobsID = DO1.mapJobsID
															AND DO.MapperID = DO1.MapperID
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


/******************************************
--Don't send the Records that have Opted Out
******************************************/
UPDATE	DO
SET		ErrorFlag = 2
FROM	DataOutNorthsideP01P02MedicalPayroll DO
		INNER JOIN camOptions OPT 	ON 	DO.OptionsID = OPT.OptionsID
									AND DO.ProductsID = OPT.ProductsID
WHERE	DO.mapJobsID = @intJobsID
AND		OPT.OptOutFlag = 1


/******************************************
Update Records that have Termd
If an employee is terming coverages, then send a D for the deduction code
******************************************/
UPDATE	DataOutNorthsideP01P02MedicalPayroll
SET		DED_REC_ID = 'D',
		EFFECTIVE_DATE = CoverageEndDate
WHERE	mapJobsID = @intJobsID
AND		CoverageEndDate IS NOT NULL


/******************************************
Update the Data to show 1/1/2003 for the Dates
******************************************/
UPDATE	DataOutNorthsideP01P02MedicalPayroll
SET		EFFECTIVE_DATE = '1/1/2003'
WHERE	mapJobsID = @intJobsID
AND		CAST(EFFECTIVE_DATE as datetime) < '1/1/2003'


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
												[dbo].[mapMax3Date](
																	CAST([CoverageBeginDate] AS datetime), 
																	CAST([CoverageChangeDate] AS datetime), 
																	CAST([CoverageCostChangeDate] AS datetime)
																	),
												@dtProductPlanDate
												)
FROM	DataOutNorthsideP01P02MedicalPayroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[DED_REC_ID] != 'D'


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
	END


/*****************************
--This is the First Feed
*****************************/
IF	@intFirstFeed = 1 OR @intSecondFeed = 1
	BEGIN
		--Don't send Opt Out OR HCR / DCR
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
					AND	ISNULL(ADO.[DEDC_SEQ],'') 	= ISNULL(DO.[DEDC_SEQ],'')
		WHERE	DO.[mapJobsID] = @intJobsID
		*/
		
		
		IF @iRemoveDRecord = 1
			BEGIN
				-- To remove the "D" record, please put the logic to error out the record 
				-- that has the termination date prior or equal to 1/1/2004.
				UPDATE	DO
				SET		[ErrorFlag] =  '7'
				FROM	DataOutNorthsideP01P02MedicalPayroll AS DO
				WHERE	DO.[mapJobsID] = @intJobsID
				AND		CAST([CoverageEndDate] AS datetime) <= CAST(@varAETerminationDate AS datetime)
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
		UPDATE	ADO
		SET		[DEDC_CAFE] =  DO.[DEDC_CAFE]
		FROM	DataOutNorthsideP01P02MedicalPayroll AS DO
				INNER JOIN ArchiveDataOutNorthsideP01P02MedicalPayroll AS ADO
					ON	ADO.[mapJobsID] 			= DO.[mapJobsID]
					AND	ADO.[MapperID]				= DO.[MapperID]
					AND	ADO.[ProductEmployerKey] 	= DO.[ProductEmployerKey]
					AND	ISNULL(ADO.[DEDC_SEQ],'') 	= ISNULL(DO.[DEDC_SEQ],'')
		WHERE	DO.[mapJobsID] = @intJobsID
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
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the DataOutBelcanC05FSAMedicalMutual Extract.'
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
