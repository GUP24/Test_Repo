create procedure stage.sp_br_Sprint_C02_GLTC_VB_Merge
		(
				@intEmployersID as int,
				@intJobsID 		as int
		)

AS

/******************************************************************
Purpose :   This Proc will merge data between inbound GLTC and VB file into 
			a single outbound GLTC VB combined table
			
Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins	09/23/2009	

History:	

	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int

	
	SET @intEmployersID 		= 42
	SET @intJobsID 				= 1340


EXEC sp_br_Sprint_C02_GLTC_VB_Merge @intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@varSQL			varchar(8000)

DECLARE	@intError		int
DECLARE	@varMessage		varchar(510)
DECLARE	@varSPName		varchar(255)
DECLARE @varLogMsg		varchar(255)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int

	
	SET @intEmployersID 		= 42
	SET @intJobsID 				= 1340

*/

SET NOCOUNT ON

SET @varLogMsg = 'Purge DataOut tables.'

DELETE FROM DataOutSprintGTLCVBPayrollHeader
DELETE FROM DataOutSprintGTLCVBPayrollDetail
DELETE FROM DataOutSprintGTLCVBPayrollTrailer

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


SET @varLogMsg = 'Insert GLTC header data into combined DataOut header table.'

INSERT INTO DataOutSprintGTLCVBPayrollHeader
	(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		PersonsID,
		SubscriberMapperID,
		IsSubscriber,
		PersonsMapperID,
		DependentsMapperID,
		MapperID,
		RecordType,
		GroupID,
		LocationID,
		ProductAmtTypeCode,
		PayrollFrequency,
		ScheduleID,
		RemitControlNo,
		PaycheckDate,
		FileCreationDate,
		Filler,
		ProductBAFFCode,
		OptionBAFFCode,
		CoverageLevelBAFFCode,
		AdditionalInformation,
		CampusProductsID,
		CampusOptionsID,
		CampuseeCoverageLevelsID,
		ProcessOrder,
		IncludeInFile,
		ArchiveData,
		ErrorFlag,
		ActionFlag
	)
SELECT 
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		PersonsID,
		SubscriberMapperID,
		IsSubscriber,
		PersonsMapperID,
		DependentsMapperID,
		MapperID,
		RecordType,
		GroupID,
		LocationID,
		ProductAmtTypeCode,
		PayrollFrequency,
		ScheduleID,
		RemitControlNo,
		PaycheckDate,
		FileCreationDate,
		Filler,
		ProductBAFFCode,
		OptionBAFFCode,
		CoverageLevelBAFFCode,
		AdditionalInformation,
		CampusProductsID,
		CampusOptionsID,
		CampuseeCoverageLevelsID,
		ProcessOrder,
		IncludeInFile,
		ArchiveData,
		ErrorFlag,
		ActionFlag
FROM	DataInSprintGLTCPayrollHeader
WHERE	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


SET @varLogMsg = 'Insert GLTC detail data into combined DataOut detail table.'

INSERT INTO DataOutSprintGTLCVBPayrollDetail
	(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		PersonsID,
		SubscriberMapperID,
		IsSubscriber,
		PersonsMapperID,
		DependentsMapperID,
		MapperID,
		RecordType,
		GroupID,
		LocationID,
		ProductAmtTypeCode,
		PayrollFrequency,
		ScheduleID,
		RemitControlNo,
		PaycheckDate,
		TransactionTypeStatus,
		StatusEffectiveDate,
		EmployeeID,
		LastName,
		FirstName,
		MiddleInitial,
		DeductionAmt,
		DepartmentID,
		SSN,
		BenefitAmount,
		AnnualSalary,
		SalaryMultiple,
		ContractChangeEffectiveDate,
		CoverageSubcodeEmployee,
		Filler23,
		GenericUserArea,
		ProductBAFFCode,
		OptionBAFFCode,
		CoverageLevelBAFFCode,
		AdditionalInformation,
		CampusProductsID,
		CampusOptionsID,
		CampuseeCoverageLevelsID,
		ProcessOrder,
		IncludeInFile,
		ArchiveData,
		ErrorFlag,
		ActionFlag
	)
SELECT 
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		PersonsID,
		SubscriberMapperID,
		IsSubscriber,
		PersonsMapperID,
		DependentsMapperID,
		MapperID,
		RecordType,
		GroupID,
		LocationID,
		ProductAmtTypeCode,
		PayrollFrequency,
		ScheduleID,
		RemitControlNo,
		PaycheckDate,
		TransactionTypeStatus,
		StatusEffectiveDate,
		EmployeeID,
		LastName,
		FirstName,
		MiddleInitial,
		DeductionAmt,
		DepartmentID,
		SSN,
		BenefitAmount,
		AnnualSalary,
		SalaryMultiple,
		ContractChangeEffectiveDate,
		CoverageSubcodeEmployee,
		Filler23,
		GenericUserArea,
		ProductBAFFCode,
		OptionBAFFCode,
		CoverageLevelBAFFCode,
		AdditionalInformation,
		CampusProductsID,
		CampusOptionsID,
		CampuseeCoverageLevelsID,
		ProcessOrder,
		IncludeInFile,
		ArchiveData,
		ErrorFlag,
		ActionFlag
FROM	DataInSprintGLTCPayrollDetail 
WHERE	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


SET @varLogMsg = 'Insert GLTC trailer data into combined DataOut trailer table.'

INSERT INTO DataOutSprintGTLCVBPayrollTrailer
	(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		PersonsID,
		SubscriberMapperID,
		IsSubscriber,
		PersonsMapperID,
		DependentsMapperID,
		MapperID,
		RecordType,
		GroupID,
		LocationID,
		ProductAmtTypeCode,
		PayrollFrequency,
		ScheduleID,
		RemitControlNo,
		PaycheckDate,
		TotalRecordCount,
		TotalDeductionAmount,
		Filler11,
		ProductBAFFCode,
		OptionBAFFCode,
		CoverageLevelBAFFCode,
		AdditionalInformation,
		CampusProductsID,
		CampusOptionsID,
		CampuseeCoverageLevelsID,
		ProcessOrder,
		IncludeInFile,
		ArchiveData,
		ErrorFlag,
		ActionFlag
	)
SELECT 
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		PersonsID,
		SubscriberMapperID,
		IsSubscriber,
		PersonsMapperID,
		DependentsMapperID,
		MapperID,
		RecordType,
		GroupID,
		LocationID,
		ProductAmtTypeCode,
		PayrollFrequency,
		ScheduleID,
		RemitControlNo,
		PaycheckDate,
		TotalRecordCount,
		TotalDeductionAmount,
		Filler11,
		ProductBAFFCode,
		OptionBAFFCode,
		CoverageLevelBAFFCode,
		AdditionalInformation,
		CampusProductsID,
		CampusOptionsID,
		CampuseeCoverageLevelsID,
		ProcessOrder,
		IncludeInFile,
		ArchiveData,
		ErrorFlag,
		ActionFlag
FROM	DataInSprintGLTCPayrollTrailer 
WHERE	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


SET @varLogMsg = 'Combine detail records from both GLTC and VB.'

UPDATE	DO
SET		DeductionAmt			= dbo.mapCobol2Int(VB.[DeductionAmt]) + dbo.mapCobol2Int(DO.[DeductionAmt]),
		TransactionTypeStatus	= CASE WHEN VB.[TransactionTypeStatus] = DO.[TransactionTypeStatus] THEN DO.[TransactionTypeStatus]
									ELSE 'C'
								END
FROM	DataInSprintVBPayrollDetail VB
INNER JOIN DataOutSprintGTLCVBPayrollDetail DO
	ON	VB.mapJobsID = DO.mapJobsID
	AND	VB.SSN		 = DO.SSN
WHERE	VB.mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


SET @varLogMsg = 'Merge detail data from VB file where no record exists in GLTC file.'

INSERT INTO DataOutSprintGTLCVBPayrollDetail
	(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		PersonsID,
		SubscriberMapperID,
		IsSubscriber,
		PersonsMapperID,
		DependentsMapperID,
		MapperID,
		RecordType,
		GroupID,
		LocationID,
		ProductAmtTypeCode,
		PayrollFrequency,
		ScheduleID,
		RemitControlNo,
		PaycheckDate,
		TransactionTypeStatus,
		StatusEffectiveDate,
		EmployeeID,
		LastName,
		FirstName,
		MiddleInitial,
		DeductionAmt,
		DepartmentID,
		SSN,
		BenefitAmount,
		AnnualSalary,
		SalaryMultiple,
		ContractChangeEffectiveDate,
		CoverageSubcodeEmployee,
		Filler23,
		GenericUserArea,
		ProductBAFFCode,
		OptionBAFFCode,
		CoverageLevelBAFFCode,
		AdditionalInformation,
		CampusProductsID,
		CampusOptionsID,
		CampuseeCoverageLevelsID,
		ProcessOrder,
		IncludeInFile,
		ArchiveData,
		ErrorFlag,
		ActionFlag
	)
SELECT	VB.mapEmployersID,
		VB.mapJobsID,
		VB.mapFileLoadLogID,
		VB.PersonsID,
		VB.SubscriberMapperID,
		VB.IsSubscriber,
		VB.PersonsMapperID,
		VB.DependentsMapperID,
		VB.MapperID,
		'D' as RecordType,
		VB.GroupID,
		VB.LocationID,
		VB.ProductAmtTypeCode,
		VB.PayrollFrequency,
		VB.ScheduleID,
		VB.RemitControlNo,
		VB.PaycheckDate,
		VB.TransactionTypeStatus,
		VB.StatusEffectiveDate,
		VB.EmployeeID,
		VB.LastName,
		VB.FirstName,
		VB.MiddleInitial,
		VB.DeductionAmt,
		VB.DepartmentID,
		VB.SSN,
		VB.BenefitAmount,
		VB.AnnualSalary,
		VB.SalaryMultiple,
		VB.ContractChangeEffectiveDate,
		VB.CoverageSubcodeEmployee,
		VB.Filler23,
		VB.GenericUserArea,
		VB.ProductBAFFCode,
		VB.OptionBAFFCode,
		VB.CoverageLevelBAFFCode,
		VB.AdditionalInformation,
		VB.CampusProductsID,
		VB.CampusOptionsID,
		VB.CampuseeCoverageLevelsID,
		VB.ProcessOrder,
		VB.IncludeInFile,
		VB.ArchiveData,
		VB.ErrorFlag,
		VB.ActionFlag
FROM	DataInSprintVBPayrollDetail VB
LEFT JOIN DataOutSprintGTLCVBPayrollDetail GLTC
	ON	VB.mapJobsID	= GLTC.mapJobsID
	AND	VB.SSN			= GLTC.SSN
WHERE	VB.mapJobsID	= @intJobsID
	AND	GLTC.SSN		IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


SET @varLogMsg = 'Update record count / Deduction sum in the trailer.'

DECLARE @intCount as int
DECLARE @intDeductionTotal as int

-- 
SELECT	@intCount			= COUNT(*)
FROM	DataOutSprintGTLCVBPayrollDetail
WHERE	mapJobsID			= @intJobsID
AND 	ErrorFlag			IS NULL

SELECT	@intDeductionTotal	= SUM(dbo.mapCobol2Int(DeductionAmt))
FROM	DataOutSprintGTLCVBPayrollDetail
WHERE	mapJobsID			= @intJobsID
AND 	ErrorFlag			IS NULL

UPDATE	DO
SET		TotalRecordCount		= RIGHT(REPLICATE('0', 10) + CAST(@intCount AS varchar(10)), 10),
		TotalDeductionAmount	= RIGHT(REPLICATE('0', 13) + dbo.mapInt2Cobol(@intDeductionTotal), 13)
FROM	DataOutSprintGTLCVBPayrollTrailer DO
WHERE	mapJobsID				= @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


SET @varLogMsg = 'Format all detail record deduction amounts into Cobol.'
UPDATE	DO
SET		DeductionAmt	= RIGHT(REPLICATE('0', 7) + dbo.mapInt2Cobol(dbo.mapCobol2Int(DeductionAmt)), 7)
FROM 	DataOutSprintGTLCVBPayrollDetail DO
WHERE 	mapJobsID		= @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END	


SET NOCOUNT OFF

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error! There was a problem with ' + @varLogMsg
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
