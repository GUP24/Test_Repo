SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_dt_Out_GetCampusDependentsTableEmployerKey_Truncate    Script Date: 4/5/2002 10:25:36 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_Out_GetCampusDependentsTableEmployerKey_Truncate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_Out_GetCampusDependentsTableEmployerKey_Truncate]
GO

CREATE procedure [dbo].[sp_dt_Out_GetCampusDependentsTableEmployerKey_Truncate] 
		(
			@intEmployersId 	int,
			@intJobsId 			int,
			@intFileLoadLogID 	int,
			@intPrintSQLOnly int = 0
		)
			     
/******************************************************************
Purpose :   This will move the Dependent Information from Campus to this database
			It will
				1.  Deletes the Table that is going to be loaded
				2.  Load the Info from the Campus based on EmployersID

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Christopher Richards	Created
			Hung Bui		Modified	07/17/2001
						1) Dropped LinkedServer
						2) Add LinkedServer
						3) Using variable names for ServerName, DatabaseName, UserName,
							and Password
			Christopher Richards	Modified	07/26/2001
						--Reads the Direction of the Load
						to grab the Source or Dest Server
						--Changed the Delete statement of the
						mapperCampus Tables so that just
						the records for the mapEmployersID 
						and mapJobs ID are Deleted

			Christopher Richards 	4.5 Compatible 		7/18/2002

			Hung Bui				5.0 Compatible 		3/11/2003
			
			Thuy Bui				06/22/2005			td #4024, Position 228 Same Address As Employee
														If this value = 1 do not send address information for dependent
														
			Richard W Collins		06/23/2005			Replaced Delete with TRUNCATE (temporary) due to performance reasons
			
			Richard W Collins		08/23/2005			Replaced TRUNC. with DELETE FROM and added Debug Print Parameter
*******************************************************************/

AS

set nocount on

DECLARE @intErrNo 				int
DECLARE @varSql		 			varchar(8000)	/* Store SQL string to execute */
DECLARE	@varLSPrefix			varchar(255)

/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT
/*Delete the old records first */
 DELETE FROM DependentsCampus
 DELETE FROM DependentsAdditionalInfoCampus


/* Insert the Persons Coverage Records from the Campus into the Clone (This Database) */
SELECT @varSql = 
	'
	INSERT 	INTO dbo.DependentsCampus
			(
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[DependentsID],
			[CampusDependentsID],
			[PersonsID],
			[CampusPersonsID],
			[EmployersID],
			[MapperID],
			[DependentOrder],
			[IsBeneficiary],
			[FirstName],
			[MiddleName],
			[LastName],
			[NameSuffix],
			[eeGenderID],
			[SSN],
			[TaxID],
			[DateOfBirth],
			[eeMaritalStatusID],
			[Title],
			[Email],
			[SameAddressAsPerson],
			[Address],
			[Address2],
			[City],
			[State],
			[Zip],
			[County],
			[Country],
			[HideUnhideFlag],
			[HomePhone],
			[WorkPhone],
			[DeathDate],
			[MedicareABeginDate],
			[MedicareAEndDate],
			[MedicareBBeginDate],
			[MedicareBEndDate],
			[MedicareNumber],
			[MedicareReason],
			[eeDependentRelationID],
			[eeDependentstatusID],
			[eeSalutationID],
			[EmployerKey],
			[DataChangeDate],
			[AuditLogonID],
			[ChangeFlag]
			)
	SELECT 	
			DISTINCT ' + 
			CONVERT(varchar, @intEmployersID) + ',' + 
			CONVERT(varchar, @intJobsID) + ',' + 
			CONVERT(varchar, @intFileLoadLogID) + ',
			D.[DependentsID],                                               -- [DependentsID]
			Null,                                           				-- [CampusDependentsID]
			D.[PersonsID],                                                  -- [PersonsID]
			Null,                                           				-- [CampusPersonsID]
			P.[EmployersID],                                                -- [EmployersID]
			D.[MapperID],                                                   -- [MapperID]
			D.[DependentOrder],                                             -- [DependentOrder]
			D.[IsBeneficiary],                                              -- [IsBeneficiary]
			LTRIM(RTRIM(D.[FirstName])),                                                  -- [FirstName]
			LTRIM(RTRIM(D.[MiddleName])),                                                 -- [MiddleName]
			LTRIM(RTRIM(D.[LastName])),                                                   -- [LastName]
			LTRIM(RTRIM(D.[NameSuffix])),                                                 -- [NameSuffix]
			D.[eeGenderID],                                                 -- [eeGenderID]
			LTRIM(RTRIM(D.[SSN])),                                                        -- [SSN]
			LTRIM(RTRIM(D.[TaxID])),                                                      -- [TaxID]
			D.[DateOfBirth],                                                -- [DateOfBirth]
			D.[eeMaritalStatusID],                                          -- [eeMaritalStatusID]
			LTRIM(RTRIM(D.[Title])),                                                      -- [Title]
			LTRIM(RTRIM(D.[Email])),                                                      -- [Email]
			D.[SameAddressAsPerson],                                        -- [SameAddressAsPerson]
			LTRIM(RTRIM(D.[Address])),                                                    -- [Address]
			LTRIM(RTRIM(D.[Address2])),                                                   -- [Address2]
			LTRIM(RTRIM(D.[City])),                                                       -- [City]
			LTRIM(RTRIM(D.[State])),                                                      -- [State]
			LTRIM(RTRIM(D.[Zip])),                                          -- [Zip]
			LTRIM(RTRIM(D.[County])),                                                     -- [County]
			LTRIM(RTRIM(D.[Country])),                                                    -- [Country]
			LTRIM(RTRIM(D.[HideUnhideFlag])),                                             -- [HideUnhideFlag]
			LTRIM(RTRIM(D.[HomePhone])),                                    -- [HomePhone]
			LTRIM(RTRIM(D.[WorkPhone])),                                    -- [WorkPhone]
			D.[DeathDate],                                                  -- [DeathDate]
			D.[MedicareABeginDate],                                         -- [MedicareABeginDate]
			D.[MedicareAEndDate],                                           -- [MedicareAEndDate]
			D.[MedicareBBeginDate],                                         -- [MedicareBBeginDate]
			D.[MedicareBEndDate],                                           -- [MedicareBEndDate]
			D.[MedicareNumber],                                             -- [MedicareNumber]
			D.[MedicareReason],                                             -- [MedicareReason]
			D.[eeDependentRelationID],                                      -- [eeDependentRelationID]
			D.[eeDependentstatusID],                                        -- [eeDependentstatusID]
			D.[eeSalutationID],                                             -- [eeSalutationID]
			D.[EmployerKey],                                                -- [EmployerKey]
			D.[DataChangeDate],                                             -- [DataChangeDate]
			D.[AuditLogonID],                                               -- [AuditLogonID]
			Null															-- [ChangeFlag]
		'
SELECT @varSql = @varSql + ' 
	FROM 	' + @varLSPrefix + '[Dependents] D
			INNER JOIN ' + @varLSPrefix + '[Persons] P 				ON 	D.EmployersID 			= 	P.EmployersID
																	AND	D.PersonsID 			= 	P.PersonsID
			INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL 	ON 	P.EmployersID 			= 	EL.EmployersID
																	AND	P.EmployersLocationID 	= 	EL.EmployersLocationID
			INNER JOIN ' + @varLSPrefix + '[Employers] E 			ON 	EL.EmployersID 			= 	E.EmployersID
	WHERE 	D.IsBeneficiary <> 4 
	AND 	E.EmployerKey = ''' + CONVERT(varchar, @intEmployersID) + '''
	AND		EL.LocationFlag = 0'

	If (@intPrintSQLOnly = 1)
		PRINT (@varSql)
	ELSE
		EXEC (@varSql)


SELECT @varSql = 
	'
	INSERT 	INTO dbo.DependentsAdditionalInfoCampus
			(
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[DependentsID],
			[EmployersID],
			[BirthState],
			[GrossAnnualPay],
			[HoursWorkedPerWeek],
			[JobTitle],
			[HireDate],
			[EmpName],
			[EmpAddress],
			[EmpAddress1],
			[EmpCity],
			[EmpState],
			[EmpZip],
			[EmpPhone],
			[EmpFTID],
			[CurrentlyWorking],
			[OccupationCode],
			[NamePrefix],
			[HealthRelatedCode],
			[Height],
			[Weight],
			[SameMailingAddressFlag],
			[MailAddress],
			[MailAddress1],
			[MailCity],
			[MailState],
			[MailZip],
			[MailCounty],
			[MailCountry],
			[SchoolName],
			[SchoolAddress],
			[SchoolAddress1],
			[SchoolCity],
			[SchoolState],
			[SchoolZip],
			[SchoolPhone],
			[CustodialFlag],
			[ResponsiblePersonCode],
			[CustodialFirstName],
			[CustodialLastName],
			[CustodialAddress],
			[CustodialAddress1],
			[CustodialCity],
			[CustodialState],
			[CustodialZip],
			[CustodialPhone],
			[EmployerKey],
			[DataChangeDate],
			[AuditLogonID] 
			)
	SELECT 	
			DISTINCT ' + 
			CONVERT(varchar, @intEmployersID) + ',' + 
			CONVERT(varchar, @intJobsID) + ',' + 
			CONVERT(varchar, @intFileLoadLogID) + ',
			DA.[DependentsID],
			DA.[EmployersID],
			DA.[BirthState],
			DA.[GrossAnnualPay],
			DA.[HoursWorkedPerWeek],
			DA.[JobTitle],
			DA.[HireDate],
			DA.[EmpName],
			DA.[EmpAddress],
			DA.[EmpAddress1],
			DA.[EmpCity],
			DA.[EmpState],
			DA.[EmpZip],
			DA.[EmpPhone],
			DA.[EmpFTID],
			DA.[CurrentlyWorking],
			DA.[OccupationCode],
			DA.[NamePrefix],
			DA.[HealthRelatedCode],
			DA.[Height],
			DA.[Weight],
			DA.[SameMailingAddressFlag],
			DA.[MailAddress],
			DA.[MailAddress1],
			DA.[MailCity],
			DA.[MailState],
			DA.[MailZip],
			DA.[MailCounty],
			DA.[MailCountry],
			DA.[SchoolName],
			DA.[SchoolAddress],
			DA.[SchoolAddress1],
			DA.[SchoolCity],
			DA.[SchoolState],
			DA.[SchoolZip],
			DA.[SchoolPhone],
			DA.[CustodialFlag],
			DA.[ResponsiblePersonCode],
			DA.[CustodialFirstName],
			DA.[CustodialLastName],
			DA.[CustodialAddress],
			DA.[CustodialAddress1],
			DA.[CustodialCity],
			DA.[CustodialState],
			DA.[CustodialZip],
			DA.[CustodialPhone],
			DA.[EmployerKey],
			DA.[DataChangeDate],
			DA.[AuditLogonID] 
		'
SELECT @varSql = @varSql + ' 
	FROM 	' + @varLSPrefix + '[Dependents] D
			INNER JOIN ' + @varLSPrefix + '[DependentsAdditionalInfo] DA 	ON 	D.EmployersID 			= 	DA.EmployersID
																			AND	D.DependentsID 			= 	DA.DependentsID
			INNER JOIN ' + @varLSPrefix + '[Persons] P 						ON 	D.EmployersID 			= 	P.EmployersID
																			AND	D.PersonsID 			= 	P.PersonsID
			INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL 			ON 	P.EmployersID 			= 	EL.EmployersID
																			AND	P.EmployersLocationID 	= 	EL.EmployersLocationID
			INNER JOIN ' + @varLSPrefix + '[Employers] E 					ON 	EL.EmployersID 			= 	E.EmployersID
	WHERE 	D.IsBeneficiary != 4 
	AND 	E.EmployerKey = ''' + CONVERT(varchar, @intEmployersID) + '''
	AND		EL.LocationFlag = 0'

			
If (@intPrintSQLOnly = 1)
	PRINT (@varSql)
ELSE
	EXEC (@varSql)

	
/***
Make any corrections
***/
UPDATE	DO
SET		eeGenderID 			= 	CASE 
									WHEN eeGenderID = -1 THEN 0
									ELSE eeGenderID
								END,
		eeMaritalStatusID	= 	CASE 
									WHEN eeMaritalStatusID = -1 THEN 0
									ELSE eeMaritalStatusID
									END,
		eeDependentStatusID	= 	CASE 
									WHEN eeDependentStatusID = -1 THEN 1
									ELSE eeDependentStatusID
								END,
		eeSalutationID 		= 	CASE 
									WHEN eeSalutationID = -1 THEN 0
									ELSE eeSalutationID
									END,
		SSN 				= 	CASE 
									WHEN LEN(LTRIM(RTRIM(SSN))) = 0 THEN NULL
									ELSE SSN
								END,
		HomePhone 			= 	CASE 
									WHEN LEN(LTRIM(RTRIM(HomePhone))) = 0 THEN NULL
									ELSE HomePhone
								END,
		WorkPhone 			= 	CASE 
									WHEN LEN(LTRIM(RTRIM(WorkPhone))) = 0 THEN NULL
									ELSE WorkPhone
								END,
		[Address] 			= 	CASE 
									WHEN [SameAddressAsPerson] = 1 THEN NULL
									ELSE [Address]
								END,
		[Address2] 			= 	CASE 
									WHEN [SameAddressAsPerson] = 1 THEN NULL
									ELSE [Address2]
								END,
		[City] 				= 	CASE 
									WHEN [SameAddressAsPerson] = 1 THEN NULL
									ELSE [City]
								END,
		[State] 			= 	CASE 
									WHEN [SameAddressAsPerson] = 1 THEN NULL
									ELSE [State]
								END,
		[Zip] 				= 	CASE 
									WHEN [SameAddressAsPerson] = 1 THEN NULL
									ELSE [Zip]
								END
FROM	DependentsCampus DO
WHERE	[mapJobsID] = @intJobsID


UPDATE	DO
SET		[EmpAddress] 			= 	CASE 
									WHEN [SameMailingAddressFlag] = 1 THEN NULL
									ELSE [EmpAddress]
								END,
		[EmpAddress1] 			= 	CASE 
									WHEN [SameMailingAddressFlag] = 1 THEN NULL
									ELSE [EmpAddress1]
								END,
		[EmpCity] 				= 	CASE 
									WHEN [SameMailingAddressFlag] = 1 THEN NULL
									ELSE [EmpCity]
								END,
		[EmpState] 			= 	CASE 
									WHEN [SameMailingAddressFlag] = 1 THEN NULL
									ELSE [EmpState]
								END,
		[EmpZip] 				= 	CASE 
									WHEN [SameMailingAddressFlag] = 1 THEN NULL
									ELSE [EmpZip]
								END
FROM	DependentsAdditionalInfoCampus DO
WHERE	[mapJobsID] = @intJobsID


IF @@ERROR <> 0 
	BEGIN
		SELECT @intErrNo  = 0
		GOTO ERRHANDLER
	END
	

RETURN


ERRHANDLER:
	IF @intErrNo = 0
		BEGIN
			 RAISERROR('New records could not be inserted into DependentsCAMPUS table.', 16, 1)
		END 
	
	RETURN

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

