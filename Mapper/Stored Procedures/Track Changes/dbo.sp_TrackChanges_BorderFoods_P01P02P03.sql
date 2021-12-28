CREATE PROCEDURE stage.sp_TrackChanges_BorderFoods_P01P02P03
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the P01 Payroll Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			11/19/2002

History:	Hung Bui			11/19/2002		Created
			Hung Bui			01/24/2003		Modified
												Change date compare from string to date
			Chris Richards		2/7/2003		Modifield
												Move this ChangeDateFormat section up so that the date parsing 
													in the update statement below will work
													
			Chris Richards		4/4/2003		Modified
												Log to the Archive Table where T, and Opt will not be logged.


Notes:		

Sample:

exec 	sp_TrackChanges_BorderFoods_P01P02P03 26, 266, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE @intTestMode 		int
	DECLARE @intFileLoadLogID	int
	SET 	@intEmployersID 	= 29
	SET 	@intJobsID 			= 319
	SET 	@intTestMode 		= 1
	SET 	@intFileLoadLogID	= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
--Flag the New Records with a N, Change Records with a C
*********************************************/
--EXEC sp_Change_Mark_New_Records		@intEmployersID, @intJobsID
UPDATE 	DO
SET 	ActionFlag = 'N'
FROM	DataOutBorderFoodsP01P02P03Payroll AS DO
		LEFT JOIN ArchiveDataOutBorderFoodsP01P02P03Payroll AS ADO	ON ADO.[mapJobsID] = DO.[mapJobsID]
																	AND ADO.[MapperID] = DO.[MapperID]
																	AND	ADO.[ProductEmployerKey] = DO.[ProductEmployerKey]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ADO.[MapperID] IS NULL


UPDATE	DO
SET		ActionFlag = 'C'
FROM	ArchiveDataOutBorderFoodsP01P02P03Payroll AS ADO
		INNER JOIN DataOutBorderFoodsP01P02P03Payroll AS DO	ON ADO.[mapJobsID] = DO.[mapJobsID] 
															AND ADO.[MapperID] = DO.[MapperID]
															AND	ADO.[ProductEmployerKey] = DO.[ProductEmployerKey]
WHERE	ADO.[mapJobsID] = @intJobsID
AND		(
			ADO.[BenefitCode] 						!= DO.[BenefitCode]
		OR	ADO.BenefitBeginDate 					!= DO.BenefitBeginDate
		OR	ISNULL(ADO.BenefitEndDate,'')			!= ISNULL(DO.BenefitEndDate,'')
		OR	ISNULL(ADO.EmployeeAmount,'') 			!= ISNULL(DO.EmployeeAmount,'')
		OR	ISNULL(ADO.SpouseAmount,'') 			!= ISNULL(DO.SpouseAmount,'')
		OR	ISNULL(ADO.ChildrenAmount,'') 			!= ISNULL(DO.ChildrenAmount,'')
		OR	ISNULL(ADO.SpouseLastName,'') 			!= ISNULL(DO.SpouseLastName,'')
		OR	ISNULL(ADO.SpouseFirstName,'') 			!= ISNULL(DO.SpouseFirstName,'')
		OR	ISNULL(ADO.SpouseDOB,'') 				!= ISNULL(DO.SpouseDOB,'')
		OR	ISNULL(ADO.YoungestChildLastName,'') 	!= ISNULL(DO.YoungestChildLastName,'')
		OR 	ISNULL(ADO.YoungestChildFirstName,'')	!= ISNULL(DO.YoungestChildFirstName,'')
		OR	ISNULL(ADO.YoungestChildDOB,'') 		!= ISNULL(DO.YoungestChildDOB,'')
		OR	ISNULL(ADO.PreTaxContribution,'')		!= ISNULL(DO.PreTaxContribution,'')
		OR	ISNULL(ADO.DeductionTier,'') 			!= ISNULL(DO.DeductionTier,'')
		OR	ADO.OptionEmployerKey 					!= DO.OptionEmployerKey
		)


/*********************************************
--Flag the Termed Records with a T
*********************************************/
-- Add termed records to this pull
INSERT	INTO DataOutBorderFoodsP01P02P03Payroll

SELECT
		ADO.[mapEmployersID],
		ADO.[mapJobsID],
		ADO.[mapFileLoadLogID],
		--[RecordID],
		ADO.[PersonsID],
		ADO.[PersonsMapperID],
		ADO.[DependentsMapperID],
		ADO.[MapperID],
		ADO.[RecordType],
		ADO.[EmployeeID],
		ADO.[BenefitCode],
		ADO.[BenefitStatus],
		ADO.[BenefitBeginDate],
		ADO.[BenefitEndDate],
		ADO.[Smoker],
		ADO.[EmployeeAmount],
		ADO.[SpouseAmount],
		ADO.[ChildrenAmount],
		ADO.[SpouseLastName],
		ADO.[SpouseFirstName],
		ADO.[SpouseDOB],
		ADO.[YoungestChildLastName],
		ADO.[YoungestChildFirstName],
		ADO.[YoungestChildDOB],
		ADO.[PreTaxContribution],
		ADO.[DeductionTier],
		ADO.[ProductsID],
		ADO.[ProductEmployerKey],
		ADO.[OptionsID],
		ADO.[OptionEmployerKey],
		ADO.[eeCoverageLevelsID],
		ADO.[CoverageBeginDate],
		ADO.[CoverageChangeDate],
		ADO.[CoverageEndDate],
		ADO.[ClassEmployerKey],
		ADO.[ErrorFlag],
		'T'
FROM	ArchiveDataOutBorderFoodsP01P02P03Payroll AS ADO
		LEFT JOIN DataOutBorderFoodsP01P02P03Payroll AS DO	ON ADO.[mapJobsID] = DO.[mapJobsID] 
															AND ADO.[MapperID] = DO.[MapperID]
															AND ADO.[ProductEmployerKey] = DO.[ProductEmployerKey]
WHERE	ADO.[mapJobsID] = @intJobsID
AND		DO.[MapperID] IS NULL


/**********************************************************************************************	
--		Update CoverageEndDate
**********************************************************************************************/
--If the Option Changes, let's stamp 1 day prior to the Current Coverage Begin Date
UPDATE 	DO
SET 	[BenefitEndDate] = DATEADD(dd, -1, PC.[CoverageBeginDate])
FROM	DataOutBorderFoodsP01P02P03Payroll DO
		INNER JOIN Persons45 P ON DO.MapperID = P.MapperID
		INNER JOIN PersonCoverage45 AS PC	ON P.[PersonsID] = PC.[PersonsID]
											AND DO.[ProductsID] = PC.[ProductsID]
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		DO.[OptionsID] != PC.[OptionsID]

--If the Option Changes, let's stamp the Location Change Date
UPDATE 	DO
SET 	[BenefitEndDate] = P.[LocationChangeDate]
FROM	DataOutBorderFoodsP01P02P03Payroll DO
		INNER JOIN Persons45 P ON DO.MapperID = P.MapperID
		INNER JOIN PersonCoverage45 AS PC	ON P.[PersonsID] = PC.[PersonsID]
											AND DO.[ProductsID] = PC.[ProductsID]
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		DO.[OptionsID] = PC.[OptionsID]


--CCR 2/7/2003 - Move this section up so that the date parsing in the update statement below will work
EXEC sp_br_ChangeDateFormat	@intEmployersID, @intJobsID, 'DataOutBorderFoodsP01P02P03Payroll', 'BenefitEndDate', 999

--Check where date is not valid
UPDATE 	DataOutBorderFoodsP01P02P03Payroll
SET 	[BenefitEndDate] = CoverageBeginDate
WHERE 	mapJobsID = @intJobsID
AND		[ActionFlag] = 'T'
AND		ISDATE(BenefitEndDate) = 0
-- HTB 20030124 CODECHANGE
-- AND		[BenefitEndDate] < CoverageBeginDate
AND	CAST(LEFT([BenefitEndDate], 2) +  '-' + SUBSTRING([BenefitEndDate], 3, 2) + '-' + RIGHT([BenefitEndDate], 4) AS datetime) < CAST(CoverageBeginDate AS datetime)


--Insert a printable record for the OptLife
INSERT	INTO DataOutBorderFoodsP01P02P03Payroll(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[RecordType],
	[EmployeeID],
	[BenefitCode],
	[BenefitStatus],
	[BenefitBeginDate],
	[BenefitEndDate],
	[Smoker],
	[EmployeeAmount],
	[SpouseAmount],
	[ChildrenAmount],
	[SpouseLastName],
	[SpouseFirstName],
	[SpouseDOB],
	[YoungestChildLastName],
	[YoungestChildFirstName],
	[YoungestChildDOB],
	[PreTaxContribution],
	[DeductionTier],
	[ProductsID],
	[ProductEmployerKey],
	[OptionsID],
	[OptionEmployerKey],
	[eeCoverageLevelsID],
	[CoverageBeginDate],
	[CoverageChangeDate],
	[CoverageEndDate],
	[ClassEmployerKey],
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
			[RecordType],
			[EmployeeID],
			[BenefitCode],
			[BenefitStatus],
			NULL,
			NULL,
			NULL,
			NULL,
			NULL,
			NULL,
			NULL,
			NULL,
			NULL,
			NULL,
			NULL,
			NULL,
			NULL,
			NULL,			
			0,
			'0',
			0,
			'0',
			NULL,
			NULL,
			NULL,
			NULL,
			NULL,
			99,
			'OPT'

	FROM 	DataOutBorderFoodsP01P02P03Payroll
	WHERE 	mapJobsID = @intJobsID
	AND		ProductEmployerKey IN ('14','16','18')
	AND		ActionFlag IS NOT NULL
	)			 

--Employee
UPDATE	DO
SET		[Smoker] 			= DO1.[Smoker],
		[EmployeeAmount] 	= DO1.[EmployeeAmount],
		[BenefitBeginDate]	= DO1.[BenefitBeginDate],
		[BenefitEndDate]	= DO1.[BenefitEndDate]
FROM	DataOutBorderFoodsP01P02P03Payroll DO
		INNER JOIN DataOutBorderFoodsP01P02P03Payroll DO1	ON DO.mapJobsID = DO1.mapJobsID
														AND	DO.MapperID = DO1.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ErrorFlag = 99
AND		DO1.ProductEmployerKey = '14'


--Update the Spouse Life Fields
UPDATE	DO
SET		[SpouseAmount]		= DO1.[SpouseAmount],
		[SpouseLastName] 	= DO1.[SpouseLastName],
		[SpouseFirstName] 	= DO1.[SpouseFirstName],
		[SpouseDOB] 		= DO1.[SpouseDOB]
FROM	DataOutBorderFoodsP01P02P03Payroll DO
		INNER JOIN DataOutBorderFoodsP01P02P03Payroll DO1	ON DO.mapJobsID = DO1.mapJobsID
														AND	DO.MapperID = DO1.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ErrorFlag = 99
AND		DO1.ProductEmployerKey = '16'


--Update the Child Life Fields
UPDATE	DO
SET		[ChildrenAmount]			= DO1.[ChildrenAmount],
		[YoungestChildLastName] 	= DO1.[YoungestChildLastName],
		[YoungestChildFirstName]	= DO1.[YoungestChildFirstName],
		[YoungestChildDOB] 			= DO1.[YoungestChildDOB]
FROM	DataOutBorderFoodsP01P02P03Payroll DO
		INNER JOIN DataOutBorderFoodsP01P02P03Payroll DO1	ON DO.mapJobsID = DO1.mapJobsID
														AND	DO.MapperID = DO1.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ErrorFlag = 99
AND		DO1.ProductEmployerKey = '18'

UPDATE	DataOutBorderFoodsP01P02P03Payroll
SET		ErrorFlag = NULL
WHERE	mapJobsID = @intJobsID
AND		ErrorFlag = 99

UPDATE	DataOutBorderFoodsP01P02P03Payroll
SET		ErrorFlag = -1
WHERE	mapJobsID = @intJobsID
AND		ProductEmployerKey IN ('14','16','18')


/**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************/
IF @intTestMode = 0
	BEGIN

	/**********************************************************************************************	
	--		Start the Transaction
	**********************************************************************************************/
	BEGIN TRANSACTION 
	
	/**********************************************************************************************	
	--				Employee Coverage / Terminated Coverage
	**********************************************************************************************/
	--Insert the New Record into the History Table
	INSERT	INTO ArchiveDataOutBorderFoodsP01P02P03PayrollHistory
	
	SELECT	*
	FROM	DataOutBorderFoodsP01P02P03Payroll
	WHERE	mapJobsID = @intJobsID
	AND		ActionFlag IN ('T','OPT')
	AND		ErrorFlag IS NULL

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 3
			GOTO ERRORHANDLER
		END
	
	
	--Delete the Old Record from the Table
	DELETE	ADO
	FROM	ArchiveDataOutBorderFoodsP01P02P03Payroll ADO
	WHERE	mapJobsID = @intJobsID
	
	IF @@ERROR != 0 
		BEGIN
			SET @intError = 4
			GOTO ERRORHANDLER
		END

	--Insert the Records into the ArchiveTerm'd Table
	INSERT	INTO ArchiveDataOutBorderFoodsP01P02P03Payroll

	SELECT	*
	FROM	DataOutBorderFoodsP01P02P03Payroll
	WHERE	mapJobsID = @intJobsID
	AND		(
				ErrorFlag IS NULL
			OR	ErrorFlag = -1
			)
	AND		(
				ActionFlag IS NULL
			OR	
				(
					ActionFlag != 'T'
				AND	ActionFlag != 'OPT'
				)
			)

	
	IF @@ERROR != 0 
		BEGIN
			SET @intError = 5
			GOTO ERRORHANDLER
		END


	/**********************************************************************************************	
	--		Commit the Transaction
	**********************************************************************************************/
	COMMIT TRANSACTION
	
	
	END




IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	/**********************************************************************************************	
	--		ROLL BACK the Transaction
	**********************************************************************************************/
	IF @@TRANCOUNT > @intBaseTranCount
		ROLLBACK TRANSACTION
		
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
