create procedure stage.sp_TrackChanges_BlueOval_Tipton_C03_UHC
								(	
									@intEmployersID		as  int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)
								


AS

/******************************************************************
Purpose :   This Proc will Determine Changes for BAFF Coverage Records


Inputs  :   EmployersID
			JobID
			intTestMode
			intLogLoadID
		
Returns :   None

Authors	:	Christopher Richards		6/19/2002

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int
/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	DECLARE	@intTestMode	int
	DECLARE	@intLogLoadID	int
	
	SET 	@intEmployersID = 58
	SET 	@intJobsID 		= 23
	SET		@intTestMode 	= 1
	SET		@intLogLoadID 	= -1
*/

SET NOCOUNT ON



/**************************************	
--Get the Defaults - BASE Tran Count
**************************************/
SET	@intBaseTranCount = @@TRANCOUNT

/***********************
DETECT CHANGES
T	Record in the ArchiveDataOutBAFFEmployeeCoverage
	These are records that we have already sent through the Job
***********************/
/**********************************************************************************************	
--				DataOutBAFFEmployeeCoverage
**********************************************************************************************/
--Get the new Tables
INSERT	INTO DataOutBlueOvalUHCC03Detail
(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[VersionIndicator],
	[SubmissionGroupID],
	[RelationshipCode],
	[EmployeeID],
	[MemberSocialSecurityNumber],
	[FormerEEID],
	[PersonnelID],
	[EmploymentDate],
	[MemberLastName],
	[MemberFirstName],
	[MemberMiddleName],
	[MemberBirthDate],
	[MemberGender],
	[MemberMaritalStatus],
	[COBFlag],
	[COBDate],
	[Language],
	[PermanentStreetAddress],
	[PermanentStreetAddress2],
	[PermanentCity],
	[PermanentState],
	[PermanentZipcode],
	[PermanentCountryCode],
	[MailingStreetAddress1],
	[MailingStreetAddress2],
	[MailingCity],
	[MailingState],
	[MailingZipcode],
	[MailingCountryCode],
	[HomePhoneNumber],
	[DeathDate],
	[XREFPayeeIndicator],
	[XREFPayeeLastName],
	[XREFPayeeFirstName],
	[XREFPayeeSSN],
	[DepartmentNbr],
	[SubDepartmentNbr],
	[MemberIndicator],
	[PrimaryPhysicianMPINLocation],
	[PrimaryPhysicianStartDate],
	[PrimaryPhysicianStopDate],
	[PrimaryPhysicianIPA],
	[PrimaryPhysicianCurrentPatientIndicator],
	[MedicareType],
	[MedicareAStartDate],
	[MedicareAStopDate],
	[MedicareBStartDate],
	[MedicareBStopDate],
	[SalaryYear],
	[Salary],
	[SalaryInAreaOOP],
	[SalaryOutAreaOOP],
	[SalaryInAreaDed],
	[SalaryOutAreaDed],
	[ComUtil1],
	[ComUtil2],
	[MemberUtility1],
	[SpecialUtility1],
	[CoverageType],
	[CoverageStartDate],
	[CoverageEndDate],
	[CoveragePaidThruDate],
	[StructureField1],
	[StructureField2],
	[StructureField3],
	[StructureField4],
	[StructureField5],
	[StructureField6],
	[StructureField7],
	[StructureField8],
	[StructureField9],
	[StructureField10],
	[MembersCovered],
	[COBRAIndicatorCancelReason],
	[EligUtil1],
	[EligUtil2],
	[EligUtil3],
	[EligLongUtil1],
	[LifeFlatAmount],
	[LifeBenefitFactor],
	[RiderDepFlag],
	[RiderCriticalIllness],
	[EndOfRecordDelimiter],
	[DatePolicyNumber],
	[DatePlanVariation],
	[DateReportingCode],
	[DatePlanCode],
	[DateMembersCoveredCode],
	[DateCancelReason],
	[ErrorFlag],
	[ActionFlag] 
)
(
	SELECT	
			ADO.[mapEmployersID],
			ADO.[mapJobsID],
			ADO.[mapFileLoadLogID],
			--[RecordID],
			ADO.[PersonsID],
			ADO.[PersonsMapperID],
			ADO.[DependentsMapperID],
			ADO.[MapperID],
			ADO.[VersionIndicator],
			ADO.[SubmissionGroupID],
			ADO.[RelationshipCode],
			ADO.[EmployeeID],
			ADO.[MemberSocialSecurityNumber],
			ADO.[FormerEEID],
			ADO.[PersonnelID],
			ADO.[EmploymentDate],
			ADO.[MemberLastName],
			ADO.[MemberFirstName],
			ADO.[MemberMiddleName],
			ADO.[MemberBirthDate],
			ADO.[MemberGender],
			ADO.[MemberMaritalStatus],
			ADO.[COBFlag],
			ADO.[COBDate],
			ADO.[Language],
			ADO.[PermanentStreetAddress],
			ADO.[PermanentStreetAddress2],
			ADO.[PermanentCity],
			ADO.[PermanentState],
			ADO.[PermanentZipcode],
			ADO.[PermanentCountryCode],
			ADO.[MailingStreetAddress1],
			ADO.[MailingStreetAddress2],
			ADO.[MailingCity],
			ADO.[MailingState],
			ADO.[MailingZipcode],
			ADO.[MailingCountryCode],
			ADO.[HomePhoneNumber],
			ADO.[DeathDate],
			ADO.[XREFPayeeIndicator],
			ADO.[XREFPayeeLastName],
			ADO.[XREFPayeeFirstName],
			ADO.[XREFPayeeSSN],
			ADO.[DepartmentNbr],
			ADO.[SubDepartmentNbr],
			ADO.[MemberIndicator],
			ADO.[PrimaryPhysicianMPINLocation],
			ADO.[PrimaryPhysicianStartDate],
			ADO.[PrimaryPhysicianStopDate],
			ADO.[PrimaryPhysicianIPA],
			ADO.[PrimaryPhysicianCurrentPatientIndicator],
			ADO.[MedicareType],
			ADO.[MedicareAStartDate],
			ADO.[MedicareAStopDate],
			ADO.[MedicareBStartDate],
			ADO.[MedicareBStopDate],
			ADO.[SalaryYear],
			ADO.[Salary],
			ADO.[SalaryInAreaOOP],
			ADO.[SalaryOutAreaOOP],
			ADO.[SalaryInAreaDed],
			ADO.[SalaryOutAreaDed],
			ADO.[ComUtil1],
			ADO.[ComUtil2],
			ADO.[MemberUtility1],
			ADO.[SpecialUtility1],
			ADO.[CoverageType],
			ADO.[CoverageStartDate],
			ADO.[CoverageEndDate],
			ADO.[CoveragePaidThruDate],
			ADO.[StructureField1],
			ADO.[StructureField2],
			ADO.[StructureField3],
			ADO.[StructureField4],
			ADO.[StructureField5],
			ADO.[StructureField6],
			ADO.[StructureField7],
			ADO.[StructureField8],
			ADO.[StructureField9],
			ADO.[StructureField10],
			ADO.[MembersCovered],
			ADO.[COBRAIndicatorCancelReason],
			ADO.[EligUtil1],
			ADO.[EligUtil2],
			ADO.[EligUtil3],
			ADO.[EligLongUtil1],
			ADO.[LifeFlatAmount],
			ADO.[LifeBenefitFactor],
			ADO.[RiderDepFlag],
			ADO.[RiderCriticalIllness],
			ADO.[EndOfRecordDelimiter],
			ADO.[DatePolicyNumber],
			ADO.[DatePlanVariation],
			ADO.[DateReportingCode],
			ADO.[DatePlanCode],
			ADO.[DateMembersCoveredCode],
			ADO.[DateCancelReason],
			ADO.[ErrorFlag],
			'T' 
	FROM	ArchiveDataOutBlueOvalUHCC03Detail ADO 
			LEFT JOIN DataOutBlueOvalUHCC03Detail DO
							ON 	DO.mapEmployersID 	= ADO.mapEmployersID
							AND	DO.mapJobsID 		= ADO.mapJobsID
							AND	DO.MapperID 		= ADO.MapperID
	WHERE 	ADO.mapJobsID = @intJobsID
	AND 	DO.mapEmployersID IS NULL
)


IF @@ERROR != 0 
	BEGIN
	SET @intError = 2
	GOTO ERRORHANDLER
	END
	
	
/**********************************************************************************************	
--				Update the CoverageEndDate
**********************************************************************************************/
UPDATE	DO
SET		CoverageEndDate = DATEADD(dd,-1,PC.CoverageBeginDate),
		ActionFlag = 'TERMD'
FROM	DataOutBlueOvalUHCC03Detail DO
		INNER JOIN Persons40 P ON DO.MapperID = P.MapperID
		INNER JOIN PersonCoverage40 PC ON P.PersonsID = PC.PersonsID
		INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ActionFlag = 'T'
AND		PROD.EmployerKey = '1'

UPDATE	DO
SET		CoverageEndDate = DATEADD(dd,-1,DC.CoverageBeginDate),
		ActionFlag = 'TERMD'
FROM	DataOutBlueOvalUHCC03Detail DO
		INNER JOIN Dependents40 D ON DO.MapperID = D.MapperID
		INNER JOIN DependentCoverage DC ON D.DependentsID = DC.DependentsID
		INNER JOIN PersonCoverage40 PC ON DC.PersonsCoverageID = PC.PersonsCoverageID
		INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ActionFlag = 'T'
AND		PROD.EmployerKey = '1'

IF @@ERROR != 0 
	BEGIN
	SET @intError = 6
	GOTO ERRORHANDLER
	END

--Change the Date Format for the Records that were added
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBlueOvalUHCC03Detail', 'CoverageEndDate',	112


/**********************************************************************************************	
--		Error The Records that did not get converted to the CoverageEndDate
**********************************************************************************************/
UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutBlueOvalUHCC03Detail DO
WHERE	DO.mapJobsID = @intJobsID
AND		DO.CoverageEndDate IS NULL
AND		DO.ActionFlag = 'T'

--Insert the Errors into the Error Table
DECLARE Csr CURSOR FOR
SELECT 	RecordID
FROM	DataOutBlueOvalUHCC03Detail
WHERE   mapJobsID = @intJobsID
AND		CoverageEndDate IS NULL
AND		ActionFlag = 'T'

SET NOCOUNT ON
OPEN Csr
FETCH NEXT FROM Csr INTO @intRecordID
WHILE (@@fetch_status <> -1)
BEGIN

    IF (@@FETCH_STATUS <> -2)

    BEGIN

		exec sp_map_InsertError		@intJobsID,
									'sp_ec_BlueOval_C03_NoCovRec',
									@intRecordID,
									'CoverageEndDate',
									'DataOutBlueOvalUHCC03Detail'
    END
    FETCH NEXT FROM Csr INTO @intRecordID
    
END
CLOSE Csr
DEALLOCATE Csr

IF @@ERROR != 0 
	BEGIN
	SET @intError = 7
	GOTO ERRORHANDLER
	END



/**********************************************************************************************	
--		Error the records that we have already sent as Termd
**********************************************************************************************/
UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutBlueOvalUHCC03Detail DO
		INNER JOIN ArchiveDataOutBlueOvalUHCC03Detail ADO ON DO.MapperID = ADO.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ActionFlag IS NULL
AND		DO.ErrorFlag IS NULL
AND		(
		DATEDIFF(d,CAST(DO.CoverageEndDate as datetime), CAST(ADO.CoverageEndDate as datetime)) = 0
		AND	DO.CoverageEndDate IS NOT NULL
		AND	ADO.CoverageEndDate IS NOT NULL
		)
		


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
	INSERT	INTO ArchiveDataOutBlueOvalUHCC03DetailHistory
	SELECT	*
	FROM	DataOutBlueOvalUHCC03Detail
	WHERE	mapJobsID = @intJobsID
	AND		ActionFlag = 'TERMD' 

	IF @@ERROR != 0 
		BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
		END
	
	
	--Delete the Old Record from the Table
	DELETE	ADO
	FROM	ArchiveDataOutBlueOvalUHCC03Detail ADO
	WHERE	mapJobsID = @intJobsID
	
	IF @@ERROR != 0 
		BEGIN
		SET @intError = 4
		GOTO ERRORHANDLER
		END

	--Insert the Records into the ArchiveTerm'd Table
	INSERT	INTO ArchiveDataOutBlueOvalUHCC03Detail
	SELECT	*
	FROM	DataOutBlueOvalUHCC03Detail
	WHERE	mapJobsID = @intJobsID
	AND		ErrorFlag IS NULL
	AND		ActionFlag IS NULL
	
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

	--Get the SP name
	SELECT	@varSPName = object_name(@@procid)

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a General Error in the SP'
			WHEN 2 THEN 'Error There was a Problem Inserting the Archive Record into the DataOut Table'
			WHEN 3 THEN 'Error There was a Problem Inserting the record into the History Table'
			WHEN 4 THEN 'Error There was a Problem deleting the current Archive Table'
			WHEN 5 THEN 'Error There was a Problem Inserting the current records into the Archive Table'
			WHEN 6 THEN 'Error There was a Problem Updating the 1 - Current CoverageBeginDate for Records'
			WHEN 7 THEN 'Error There was a Problem Performing the Error Logging'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN



go
dba.stagetodbo
go
