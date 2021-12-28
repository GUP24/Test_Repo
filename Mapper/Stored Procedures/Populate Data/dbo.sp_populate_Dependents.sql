----EXEC DBA.StageToDBO

/*
SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO
*/

/****** Object:  Stored Procedure dbo.sp_populate_Dependents    Script Date: 4/5/2002 10:25:44 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_populate_Dependents]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_populate_Dependents]
GO

CREATE PROCEDURE [STAGE].[sp_populate_Dependents]
	@iEmpID	int,
	@iJobId	int,
	@iDemo	int = 0

/******************************************************************
Purpose :   This stored procedure will populate data from the BAFFInDependents table
			to the Dependents table

Inputs  :	@iEmpID		Employers ID
			@iJobID		Job ID

Returns :   None

Authors :	Hung Bui	Created		08/16/2001
			Hung Bui	Modified 	11/07/2001
									Update to 3.1
			Hung Bui	Modified	05/09/2002
									Added code for 4.0
			Hung Bui	Modified	07/17/2002
									Clean up code for 4.5
			Hung Bui	Modified	03/13/2003
									Clean up code for 5.0
			R.Collins	Modified	08/23/2005
									Removed TRUNC. and Replaced with DELETE FROM
			R.Collins	Modified	04/01/2008
									Added Dependents66 Data Table
									
			Gopala		Modified	10/03/2008				TD #3127
									Added ExternalKey to Dependents66 table
									
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @iErrNo	int
DECLARE @iAudiltID	int

DECLARE	@vcMsg	varchar(255)

SET @iAudiltID = -99

SET @iDemo = ISNULL(@iDemo, 0)

-- Clean out old data
DELETE FROM Dependents50
DELETE FROM Dependents66
DELETE FROM DependentsAdditionalInfo50


IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1
		
		GOTO ERRORHANDLER
	END
	

BEGIN TRANSACTION Insert_Dependent_Information

IF @iDemo = 0
	BEGIN
		-- Add Dependents50 data
		INSERT 	INTO Dependents50

		SELECT	d.mapEmployersID AS mapEmployersID,
				d.mapJobsID AS mapJobsID,
				d.mapFileLoadLogID AS mapFileLoadLogID,		
				CAST(d.DependentsID AS int) AS DependentsID,
				Null AS CampusDependentsID,
				e.RecordID AS PersonsID,
				Null AS CampusPersonsID,
				CE.[EmployersID] AS [EmployersID],
				d.[DependentGUID] AS [MapperID],
				CAST(d.DependentOrder AS tinyint) AS DependentOrder,
				CAST(d.IsBeneficiary AS tinyint) AS IsBeneficiary,
				d.FirstName AS FirstName,
				d.MiddleName AS MiddleName,
				d.LastName AS LastName,
				d.NameSuffix AS NameSuffix,
				d.Gender AS eeGenderID,
				d.SSN AS SSN,
				Null AS TaxID,
				d.DateOfBirth AS DateOfBirth,
				CAST(d.MaritalStatusID AS int) AS eeMaritalStatusID,
				d.Title AS Title,
				d.Email AS Email,
				CAST(d.SameAddressAsPerson AS tinyint) AS SameAddressAsPerson,
				d.Address AS Address,
				d.Address2 AS Address2,
				d.City AS City,
				d.State AS State,
				Zip =
					CASE
						WHEN d.ZipExt IS NOT NULL THEN LTRIM(RTRIM(d.Zip)) + '-' + LTRIM(RTRIM(d.ZipExt))
						ELSE d.Zip
					END,
				d.County AS County,
				d.Country AS Country,
				0 AS [HideUnhideFlag],
				d.HomePhone AS HomePhone,
				d.WorkPhone AS WorkPhone,
				d.[DeathDate] AS [DeathDate],
				d.MedicareABeginDate AS MedicareABeginDate,
				d.MedicareAEndDate AS MedicareAEndDate,
				d.MedicareBBeginDate AS MedicareBBeginDate,
				d.MedicareBEndDate AS MedicareBEndDate,
				d.MedicareNumber AS MedicareNumber,
				d.MedicareReason AS MedicareReason,
				CAST(d.DependentRelationID AS tinyint) AS eeDependentRelationID,
				CAST(d.DependentStatusID AS int) AS eeDependentStatusID,
				ISNULL(d.SalutationID, 0) AS eeSalutationID,
				d.EmployerKey AS EmployerKey,
				-- ISNULL(d.COBRAFlag, 0) AS COBRAFlag,
				GETDATE() AS DataChangeDate,
				@iAudiltID AS AuditLogonID,
				Null AS ChangeFlag

		FROM	BAFFInEmployees AS e 
				INNER JOIN camEmployers AS ce 
					ON ce.EmployerKey = CAST(e.mapEmployersID AS VARCHAR)
				INNER JOIN BAFFInDependents AS d 
					ON e.SSN = d.EmployeeSSN

		WHERE	e.mapEmployersID = @iEmpID
		AND		e.mapJobsID = @iJobID
		AND		(e.ErrorFlag IS NULL)
		AND		(d.ErrorFlag IS NULL)

		IF @@ERROR != 0
			BEGIN
				ROLLBACK TRANSACTION Insert_Dependent_Information
				
				SET @iErrNo = 2

				GOTO ERRORHANDLER
			END


		-- Add Dependents66 data
		INSERT 	INTO Dependents66

		SELECT	d.mapEmployersID AS mapEmployersID,
				d.mapJobsID AS mapJobsID,
				d.mapFileLoadLogID AS mapFileLoadLogID,		
				CAST(d.DependentsID AS int) AS DependentsID,
				Null AS CampusDependentsID,
				e.RecordID AS PersonsID,
				Null AS CampusPersonsID,
				CE.[EmployersID] AS [EmployersID],
				d.[DependentGUID] AS [MapperID],
				CAST(d.DependentOrder AS tinyint) AS DependentOrder,
				CAST(d.IsBeneficiary AS tinyint) AS IsBeneficiary,
				d.FirstName AS FirstName,
				d.MiddleName AS MiddleName,
				d.LastName AS LastName,
				d.NameSuffix AS NameSuffix,
				d.Gender AS eeGenderID,
				d.SSN AS SSN,
				Null AS TaxID,
				d.DateOfBirth AS DateOfBirth,
				CAST(d.MaritalStatusID AS int) AS eeMaritalStatusID,
				d.Title AS Title,
				d.Email AS Email,
				CAST(d.SameAddressAsPerson AS tinyint) AS SameAddressAsPerson,
				d.Address AS Address,
				d.Address2 AS Address2,
				d.City AS City,
				d.State AS State,
				Zip =
					CASE
						WHEN d.ZipExt IS NOT NULL THEN LTRIM(RTRIM(d.Zip)) + '-' + LTRIM(RTRIM(d.ZipExt))
						ELSE d.Zip
					END,
				d.County AS County,
				d.Country AS Country,
				0 AS [HideUnhideFlag],
				d.HomePhone AS HomePhone,
				d.WorkPhone AS WorkPhone,
				d.[DeathDate] AS [DeathDate],
				d.MedicareABeginDate AS MedicareABeginDate,
				d.MedicareAEndDate AS MedicareAEndDate,
				d.MedicareBBeginDate AS MedicareBBeginDate,
				d.MedicareBEndDate AS MedicareBEndDate,
				d.MedicareNumber AS MedicareNumber,
				d.MedicareReason AS MedicareReason,
				CAST(d.DependentRelationID AS tinyint) AS eeDependentRelationID,
				CAST(d.DependentStatusID AS int) AS eeDependentStatusID,
				ISNULL(d.SalutationID, 0) AS eeSalutationID,
				d.EmployerKey AS EmployerKey,
				-- ISNULL(d.COBRAFlag, 0) AS COBRAFlag,
				GETDATE() AS DataChangeDate,
				@iAudiltID AS AuditLogonID,
				Null AS ChangeFlag,
				ISNULL(d.VerificationFlag,0),
				ISNULL(d.VerificationChangeDate,getdate()),
				--#TD #3127
				d.ExternalKey
		FROM	BAFFInEmployees AS e 
				INNER JOIN camEmployers AS ce 
					ON ce.EmployerKey = CAST(e.mapEmployersID AS VARCHAR)
				INNER JOIN BAFFInDependents AS d 
					ON e.SSN = d.EmployeeSSN

		WHERE	e.mapEmployersID = @iEmpID
		AND		e.mapJobsID = @iJobID
		AND		(e.ErrorFlag IS NULL)
		AND		(d.ErrorFlag IS NULL)

		IF @@ERROR != 0
			BEGIN
				ROLLBACK TRANSACTION Insert_Dependent_Information
				
				SET @iErrNo = 2

				GOTO ERRORHANDLER
			END


		-- Add DependentsAdditionalInfo50 data
		INSERT 	INTO DependentsAdditionalInfo50

		SELECT	DA.[mapEmployersID] AS mapEmployersID,
				DA.[mapJobsID] AS mapJobsID,
				DA.[mapFileLoadLogID] AS mapFileLoadLogID,
				d.[DependentsID] AS DependentsID,
				Null AS CampusDependentsID,
				CE.[EmployersID] AS [EmployersID],
				DA.[BirthState] AS BirthState,
				CAST(DA.[GrossAnnualPay] AS float) AS GrossAnnualPay,
				CAST(DA.[HoursWorkedPerWeek] AS float) AS HoursWorkedPerWeek,
				DA.[JobTitle] AS JobTitle,
				CAST(DA.[HireDate] AS smalldatetime) AS HireDate,
				DA.[EmpName] AS EmpName,
				DA.[EmpAddress] AS EmpAddress,
				DA.[EmpAddress2] AS EmpAddress1,
				DA.[EmpCity] AS EmpCity,
				DA.[EmpState] AS EmpState,
				DA.[EmpZip] AS EmpZip,
				DA.[EmpPhone] AS [EmpPhone],
				DA.[EmpFTIN] AS [EmpFTID],
				CAST(DA.[CurrentlyWorking] AS tinyint) AS CurrentlyWorking,
				DA.[OccupationCode] AS OccupationCode,
				DA.[NamePrefix] AS [NamePrefix],
				DA.[HealthRelatedCode] AS [HealthRelatedCode],
				DA.[Height] AS [Height],
				DA.[Weight] AS [Weight],
				DA.[SameMailingAddressFlag] AS [SameMailingAddressFlag],
				DA.[MailAddress] AS [MailAddress],
				DA.[MailAddress1] AS [MailAddress1],
				DA.[MailCity] AS [MailCity],
				DA.[MailState] AS [MailState],
				DA.[MailZip] AS [MailZip],
				DA.[MailCounty] AS [MailCounty],
				DA.[MailCountry] AS [MailCountry],
				DA.[SchoolName] AS [SchoolName],
				DA.[SchoolAddress] AS [SchoolAddress],
				DA.[SchoolAddress1] AS [SchoolAddress1],
				DA.[SchoolCity] AS [SchoolCity],
				DA.[SchoolState] AS [SchoolState],
				DA.[SchoolZip] AS [SchoolZip],
				DA.[SchoolPhone] AS [SchoolPhone],
				DA.[CustodialFlag] AS [CustodialFlag],
				DA.[ResponsiblePersonCode] AS [ResponsiblePersonCode],
				DA.[CustodialFirstName] AS [CustodialFirstName],
				DA.[CustodialLastName] AS [CustodialLastName],
				DA.[CustodialAddress] AS [CustodialAddress],
				DA.[CustodialAddress1] AS [CustodialAddress1],
				DA.[CustodialCity] AS [CustodialCity],
				DA.[CustodialState] AS [CustodialState],
				DA.[CustodialZip] AS [CustodialZip],
				DA.[CustodialPhone] AS [CustodialPhone],
				DA.[EmployerKey] AS EmployerKey,
				GETDATE() AS DataChangeDate,
				@iAudiltID AS AuditLogonID,
				Null AS ChangeFlag

		FROM	BAFFInEmployees AS e 
				INNER JOIN camEmployers AS ce 
					ON ce.EmployerKey = CAST(e.mapEmployersID AS VARCHAR)
				INNER JOIN BAFFInDependents AS d 
					ON e.SSN = d.EmployeeSSN
				INNER JOIN DataInBAFFDependentAdditionalInformation AS DA
					ON DA.DependentsID = d.DependentsID

		WHERE	e.mapEmployersID = @iEmpID
		AND		e.mapJobsID = @iJobID
		AND		(e.ErrorFlag IS NULL)
		AND		(d.ErrorFlag IS NULL)
		AND		(DA.ErrorFlag IS NULL)

		IF @@ERROR != 0
			BEGIN
				ROLLBACK TRANSACTION Insert_Dependent_Information
				
				SET @iErrNo = 3

				GOTO ERRORHANDLER
			END
	END


COMMIT TRANSACTION Insert_Dependent_Information


RETURN


ERRORHANDLER:
	SELECT @vcMsg =
		CASE @iErrNo
			WHEN 1 THEN 'Cannot TRUNCATE Dependent tables.'
			
			WHEN 2 THEN 'Cannot INSERT records from Dependents50 table.'
			
			WHEN 3 THEN 'Cannot INSERT records from DependentsAdditionalInfo50 table.'
			
			ELSE 'Encountered unknown error.'
		END
		
	ROLLBACK TRANSACTION Insert_Dependent_Information
	
	RAISERROR(@vcMsg, 16, 1)
	
	RETURN



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

