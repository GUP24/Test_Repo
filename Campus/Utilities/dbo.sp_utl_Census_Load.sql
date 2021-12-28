/*
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_utl_Census_Load]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_utl_Census_Load]
GO
*/
--EXEC DBA.StageToDBO


CREATE PROCEDURE [STAGE].[sp_utl_Census_Load]
		(	
			@intEmployersID		as int,
			@intJobsID 			as int,
			@intScub			as tinyint = 1,
			@intCreateLogon		as tinyint = 0,
			@intTriggerByPassOn	as tinyint = 0		-- Used to allow developers to run without executing Enable / Disable trigger 
													--	(run with trigger by-pass ON in Campus)
		)

AS

/******************************************************************
Purpose :	This Proc will load Census data into Campus using Bulk update

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui			02/09/2005

History:	Thuy Bui			06/20/2005	6.6

			Thuy Bui			10/03/2006	Put records directly into PersonCoverage table so that we will not
											overload the nightly job
											
			Richard W Collins	02/06/2007	Added logic to put AppDependentCoverage records into Dependent
											coverage to mimic the trigger's behavior
											
			Richard W Collins	02/08/2007	Call to new Create Logon version 2 for enabling triggers on error
											trapping
											
			Richard W Collins	02/09/2007	Added code to distinguish when to load AppPersonsCoverageLevel
											and PersonsCoverageLevel 
											
			Richard W Collins	10/10/2007	Added coding to populate AppPersonCoverageHistory, PersonCoverageHistory
											AppDependentCoverageHistory and DependentCoverageHistory
											
			Richard W Collins	12/20/2007	Added coding to Populate ProductsID, OptionsID, eeCoverageLevelsID, CarrierStartDate, 
											CarrierTerminationDate, ProdOptCovTermination date to the AppDependentCoverage
											and DependentCoverage Tables.
											
			Richard W Collins	04/01/2008	Added VerificationFlag and VerificationChangeDate to Dependents50 and DependentsHistory											
			
			Richard W Collins	09/09/2008	Added Trigger Bypass Capability
			
			Richard W Collins	10/03/2008	Added Persons.EmployeeID and Dependents.ExternalKey
			
			Gopala				01/18/2010	Added logic to insert into History for the following tables:
											PersonAdditionalInfoHistory
											PersonInfoValueHistory
											PersonOrgDateValueHistory
											PersonOrgValueHistory
											PersonSalaryValueHistory
											BeneficiaryCoveragePercentsHistory
											

Notes:		
			Tables to be loaded
				AppDependentCoverage50					Done
				AppPersonCoverage50						Done
				BeneficiaryCoveragePercents50			Done
				ConsolidatedPendingPersCoverage50		Not needed
				DependentCOBCoverage50					Done
				DependentCoverage50						Not needed	
				DependentCoverageProductOption50		Not needed
				Dependents50							Done
				DependentsAdditionalInfo50				Done
				NextYearSalaries50						Done
				PendingPersCoverage50					Done
				PersonAdditionalInfo50					Done
				PersonCOBCoverage50						Done
				PersonCoverage50						Not needed
				PersonInfoValue50						Done
				PersonOrgDateValue50					Done
				PersonOrgValue50						Done
				Persons50								Done
				PersonSalaryIllustration50				Not needed
				PersonSalaryValue50						Done
				PersonsLevelCoverage50					Done
			1) We need to make sure to insert history information for tables that we disabled the triggers.
			2) Logon creation is different for each client.

FieldID	FieldName					Table
	1	PersonsID					Persons
	2	PersonsCoverageID			Max of PersonCoverage, AppPersonCoverage and PendingPersCoverage
	3	AppPersonRecordID			AppPersonCoverage
	4	PendingPersRecordID			PendingPersCoverage
	5	PersonsCoverageID			Max of NextYearPersonCoverage and NextYearPendingPersCoverage
	6	DependentsID				Dependents
	7	DependentCoveragesID		Max of DependentCoverage and AppDependentCoverage
	8	AppDepRecordID				AppDependentCoverage
	9	DependentCoveragesID		NextYearDependentCoverage
	10	PersonCOBCoverageID			PersonCOBCoverage
	11	TableRecordID				PersonDependentCOBRACoverage
	12	RejectedID					RejectedAppDependentCoverage
	13	RejectedAppID				RejectedAppPersonCoverage
	14	RejectedID					RejectedNYPendingPersCoverage
	15	RejectedID					RejectedPendingPersCoverage


Sample:
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@mUpdateNumber	money


/*
DECLARE	@intEmployersID as 	int, 
		@intJobsID 		as 	int,
		@intScub		as	int,
		@intCreateLogon as	int

SELECT	@intEmployersID = xx, 
		@intJobsID 		= xxx,
		@intScub 		= 1,
		@intCreateLogon = 1
*/


/******************************************************************
		Scrub email & SSN
*******************************************************************/
IF @intScub = 1
	BEGIN
		UPDATE 	p
		SET 	[Email]	=	'moxie@vector1209.com', 
				SSN		=	LEFT(		RIGHT(REPLICATE('0', 9) + CAST(PERSONSID AS VARCHAR), 9), 3) + 
							'-' +
							SUBSTRING(	RIGHT(REPLICATE('0', 9) + CAST(PERSONSID AS VARCHAR), 9), 4, 2) + 
							'-' +
							RIGHT(		RIGHT(REPLICATE('0', 9) + CAST(PERSONSID AS VARCHAR), 9), 4)
		FROM	Persons50 AS p
		WHERE 	[mapEmployersID] = @intEmployersID
	END
	
	
/******************************************************************
		Update ChangeFlag in Persons50 for records that have not
		already inserted into Campus
*******************************************************************/
UPDATE 	MP
SET		[ChangeFlag]	=	'S'
FROM	Persons50 AS MP
WHERE	MP.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


PRINT	'Update ChangeFlag'


/******************************************************************
		Add MAX(PersonsID) to CampusPersonsID in Persons50 for records 
		that are going to be inserted
*******************************************************************/
DECLARE	@FieldID 		int,
		@Range 			int,
		@AuditLogonID 	int,
		@StartID 		int,
		@EndID 			int

DECLARE	@iMaxPersonID	int

SELECT	@FieldID 		= 1,
		@Range 			= 1,
		@AuditLogonID 	= -99,
		@StartID 		= 0,
		@EndID 			= 0


SET		@Range = 
			(
				SELECT 	COUNT(*)
				FROM	Persons50
				WHERE	[mapJobsID] = @intJobsID
				AND		ISNULL([ChangeFlag], '') = 'S'
			)


IF @Range > 0
	BEGIN
		/******************************************************************
				Get the start and end id of a block of id in the range of all record
				in the Persons50 table
		*******************************************************************/
		EXEC dbo.stp_S_NewID	@FieldID 			= 	@FieldID,
								@Range 				= 	@Range,
								@PersonsID 			= 	0,
								@ProductsID 		= 	0,
								@EmployersID 		= 	0,
								@DependentsID 		= 	0,
								@PersonsCoverageID 	= 	0,
								@AuditLogonID 		= 	@AuditLogonID,
								@StartID 			= 	@StartID	OUTPUT,
								@EndID 				= 	@EndID		OUTPUT

		/*
		SELECT	@iMaxPersonID = MAX([PersonsID])
		FROM	Persons
		*/

		SET	@iMaxPersonID = @StartID - 1

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 2

				GOTO ERRORHANDLER
			END


		PRINT	'Get MAX(PersonsID)'


		/******************************************************************
				Set up CampusPersonsID in Persons50 for records that are
				going to be inserted starting with 1.
		*******************************************************************/
		create table #tmp
			  (
				[id_num] 	int 	IDENTITY(1, 1),
				[PersonsID]	int
			  )


		INSERT	INTO #tmp
				(
					[PersonsID]
				)
		SELECT	MP.[PersonsID]
		FROM	Persons50 AS MP
		WHERE	MP.[mapJobsID] = @intJobsID
		ORDER BY	
				MP.[SSN]


		UPDATE 	MP
		SET		[CampusPersonsID]	=	t.[id_num] + @iMaxPersonID
		FROM	Persons50 AS MP
				INNER JOIN #tmp AS t	ON	t.[PersonsID]	=	MP.[PersonsID]
		WHERE	MP.[mapJobsID] = @intJobsID


		DROP TABLE #tmp


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 3

				GOTO ERRORHANDLER
			END


		PRINT	'Set up CampusPersonsID'


		/******************************************************************
				Disable all trigger on Persons
		*******************************************************************/
		IF(@intTriggerByPassOn = 0)
		BEGIN
			ALTER TABLE Persons 
				DISABLE TRIGGER 
					ALL
		END

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 4

				GOTO ERRORHANDLER
			END


		PRINT	'Disable all trigger on Persons'


		/************************************************************
				Insert the PERSON Data into Campus
		************************************************************/
		BEGIN TRANSACTION LoadPersons

		INSERT	INTO Persons(
				[PersonsID],
				[EmployersID],
				[EmployersLocationID],
				-- [MapperID],
				[eeSalutationID],
				[FirstName],
				[MiddleName],
				[LastName],
				[NameSuffix],
				[eeGenderID],
				[SSN],
				[TaxID],
				[DateOfBirth],
				[BirthState],
				[eeMaritalStatusID],
				[Title],
				[Department],
				[Address],
				[Address2],
				[City],
				[State],
				[Zip],
				[County],
				[Country],
				[HomePhone],
				[WorkPhone],
				[CellularPhone],
				[Fax],
				[Email],
				[OccupationCode],
				[OverrideEligibilityFlag],
				[OverrideZip],
				[OverrideState],
				[HandiCapStatus],
				[eeClassID],
				[PreviouseeClassID],
				[eePersonStatusID],
				[PayCycleID],
				[HoursWorkedPerWeek],
				[PayCheckFreq],
				[HireDate],
				[LocationChangeDate],
				[AddressChangeDate],
				[AdjustedHireDate],
				[TerminationDate],
				[LastTerminationDate],
				[RetirementDate],
				[LeaveofAbsenceDate],
				[LeaveofAbsenceReturnDate],
				[LTDDate],
				[LTDReturnDate],
				[DeathDate],
				[ClassDate],
				[UserName],
				[LogonID],
				[EmployerKey],
				[LeaveOfAbsenceReason],
				[TerminationReason],
				[MedicareABeginDate],
				[MedicareAEndDate],
				[MedicareBBegindate],
				[MedicareBEndDate],
				[MedicareNumber],
				[MedicareReason],
				[HCEFlag],
				[SSNFlag],
				[IVRPin],
				[EmployeeID],
				[DataChangeDate],
				[AuditLogonID]
				)
				(
				SELECT 	DISTINCT
						P.[CampusPersonsID],                                              -- [CampusPersonsID]
						P.[EmployersID],                                                  -- [EmployersID]
						P.[EmployersLocationID],                                          -- [EmployersLocationID]
						-- P.[MapperID],                                                     -- [MapperID]
						P.[eeSalutationID],                                               -- [eeSalutationID]
						P.[FirstName],                                                    -- [FirstName]
						P.[MiddleName],                                                   -- [MiddleName]
						P.[LastName],                                                     -- [LastName]
						P.[NameSuffix],                                                   -- [NameSuffix]
						P.[eeGenderID],                                                   -- [eeGenderID]
						P.[SSN],                                                          -- [SSN]
						P.[TaxID],                                                        -- [TaxID]
						P.[DateOfBirth],                                                  -- [DateOfBirth]
						P.[BirthState],                                                   -- [BirthState]
						P.[eeMaritalStatusID],                                            -- [eeMaritalStatusID]
						P.[Title],                                                        -- [Title]
						P.[Department],                                                   -- [Department]
						P.[Address],                                                      -- [Address]
						P.[Address2],                                                     -- [Address2]
						P.[City],                                                         -- [City]
						P.[State],                                                        -- [State]
						P.[Zip],                                                          -- [Zip]
						P.[County],                                                       -- [County]
						P.[Country],                                                      -- [Country]
						P.[HomePhone],                                                    -- [HomePhone]
						P.[WorkPhone],                                                    -- [WorkPhone]
						P.[CellularPhone],                                                -- [CellularPhone]
						P.[Fax],                                                          -- [Fax]
						P.[Email],                                                        -- [Email]
						P.[OccupationCode],                                               -- [OccupationCode]
						P.[OverrideEligibilityFlag],                                      -- [OverrideEligibilityFlag]
						P.[OverrideZip],                                                  -- [OverrideZip]
						P.[OverrideState],                                                -- [OverrideState]
						P.[HandiCapStatus],                                               -- [HandiCapStatus]
						P.[eeClassID],                                                    -- [eeClassID]
						P.[PreviouseeClassID],                                            -- [PreviouseeClassID]
						P.[eePersonStatusID],                                             -- [eePersonStatusID]
						P.[PayCycleID],                                                   -- [PayCycleID]
						P.[HoursWorkedPerWeek],                                           -- [HoursWorkedPerWeek]
						P.[PayCheckFreq],                                                 -- [PayCheckFreq]
						P.[HireDate],                                                     -- [HireDate]
						P.[LocationChangeDate],                                           -- [LocationChangeDate]
						P.[AddressChangeDate],                                            -- [AddressChangeDate]
						P.[AdjustedHireDate],                                             -- [AdjustedHireDate]
						P.[TerminationDate],                                              -- [TerminationDate]
						P.[LastTerminationDate],                                          -- [LastTerminationDate]
						P.[RetirementDate],                                               -- [RetirementDate]
						P.[LeaveofAbsenceDate],                                           -- [LeaveofAbsenceDate]
						P.[LeaveofAbsenceReturnDate],                                     -- [LeaveofAbsenceReturnDate]
						P.[LTDDate],                                                      -- [LTDDate]
						P.[LTDReturnDate],                                                -- [LTDReturnDate]
						P.[DeathDate],                                                    -- [DeathDate]
						P.[ClassDate],                                                    -- [ClassDate]
						P.[UserName],                                                     -- [UserName]
						P.[LogonID],                                                      -- [LogonID]
						P.[EmployerKey],                                                  -- [EmployerKey]
						P.[LeaveOfAbsenceReason],                                         -- [LeaveOfAbsenceReason]
						P.[TerminationReason],                                            -- [TerminationReason]
						P.[MedicareABeginDate],                                           -- [MedicareABeginDate]
						P.[MedicareAEndDate],                                             -- [MedicareAEndDate]
						P.[MedicareBBegindate],                                           -- [MedicareBBegindate]
						P.[MedicareBEndDate],                                             -- [MedicareBEndDate]
						P.[MedicareNumber],                                               -- [MedicareNumber]
						P.[MedicareReason],                                               -- [MedicareReason]
						P.[HCEFlag],                                                      -- [HCEFlag]
						P.[SSNFlag],                                                      -- [SSNFlag]
						P.[IVRPin],                                                       -- [IVRPin]
						P.[EmployeeID],													  -- [EmployeeID]
						GETDATE(),                                               		-- [DataChangeDate]
						P.[AuditLogonID]                                                 -- [AuditLogonID]
				FROM 	Persons50 P 
				WHERE	P.[mapJobsID] = @intJobsID
				AND		ISNULL(P.[ChangeFlag], '') != 'I'
				)
				ORDER BY
						P.[SSN]


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 5

				ROLLBACK TRANSACTION LoadPersons

				GOTO ERRORHANDLER
			END


		COMMIT TRANSACTION LoadPersons


		PRINT	'Inserted Persons data'


		/******************************************************************
				Enable all trigger on Persons
		*******************************************************************/
		IF(@intTriggerByPassOn = 0)
		BEGIN
			ALTER TABLE Persons 
				ENABLE TRIGGER 
					ALL
		END


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 6

				GOTO ERRORHANDLER
			END


		PRINT	'Enabled all trigger on Persons'
	
        
		/******************************************************************
				Update Person50.ChangeFlag to insert
		*******************************************************************/
		UPDATE	MP
		SET		[ChangeFlag] = 'I'
		FROM	Persons50 AS MP
				INNER JOIN Persons AS CP	ON	CP.[EmployersID]	=	MP.[EmployersID]
											AND	CP.[SSN]			=	MP.[SSN]
											AND	CP.[PersonsID]		=	ISNULL(MP.[CampusPersonsID], 0)
		WHERE	MP.[mapJobsID] = @intJobsID
		AND		ISNULL(MP.[ChangeFlag], '') != 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 7

				GOTO ERRORHANDLER
			END


		PRINT	'Updated Person50.ChangeFlag to insert'


		/******************************************************************
				Update CampusPersonsID in other Person related table
		*******************************************************************/
		-- PersonAdditionalInfo50
		UPDATE 	tn
		SET		[CampusPersonsID]	=	MP.[CampusPersonsID],
				[ChangeFlag]		=	'S'
		FROM	Persons50 AS MP
				INNER JOIN PersonAdditionalInfo50 AS tn	ON	tn.[mapJobsID]		=	MP.[mapJobsID]
														AND	tn.[EmployersID]	=	MP.[EmployersID]
														AND	tn.[PersonsID]		=	MP.[PersonsID]
		WHERE	MP.[mapJobsID] = @intJobsID
		AND		MP.[ChangeFlag] = 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 8

				GOTO ERRORHANDLER
			END


		PRINT	'Updated CampusPersonsID PersonAdditionalInfo50'


		-- PersonInfoValue50
		UPDATE 	tn
		SET		[CampusPersonsID]	=	MP.[CampusPersonsID],
				[ChangeFlag]		=	'S'
		FROM	Persons50 AS MP
				INNER JOIN PersonInfoValue50 AS tn	ON	tn.[mapJobsID]		=	MP.[mapJobsID]
													AND	tn.[EmployersID]	=	MP.[EmployersID]
													AND	tn.[PersonsID]		=	MP.[PersonsID]
		WHERE	MP.[mapJobsID] = @intJobsID
		AND		MP.[ChangeFlag] = 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9

				GOTO ERRORHANDLER
			END


		PRINT	'Updated CampusPersonsID PersonInfoValue50'


		-- PersonOrgDateValue50
		UPDATE 	tn
		SET		[CampusPersonsID]	=	MP.[CampusPersonsID],
				[ChangeFlag]		=	'S'
		FROM	Persons50 AS MP
				INNER JOIN PersonOrgDateValue50 AS tn	ON	tn.[mapJobsID]		=	MP.[mapJobsID]
														AND	tn.[EmployersID]	=	MP.[EmployersID]
														AND	tn.[PersonsID]		=	MP.[PersonsID]
		WHERE	MP.[mapJobsID] = @intJobsID
		AND		MP.[ChangeFlag] = 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10

				GOTO ERRORHANDLER
			END


		PRINT	'Updated CampusPersonsID PersonOrgDateValue50'


		-- PersonOrgValue50
		UPDATE 	tn
		SET		[CampusPersonsID]	=	MP.[CampusPersonsID],
				[ChangeFlag]		=	'S'
		FROM	Persons50 AS MP
				INNER JOIN PersonOrgValue50 AS tn	ON	tn.[mapJobsID]		=	MP.[mapJobsID]
													AND	tn.[EmployersID]	=	MP.[EmployersID]
													AND	tn.[PersonsID]		=	MP.[PersonsID]
		WHERE	MP.[mapJobsID] = @intJobsID
		AND		MP.[ChangeFlag] = 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 11

				GOTO ERRORHANDLER
			END


		PRINT	'Updated CampusPersonsID PersonOrgValue50'


		-- PersonSalaryValue50
		UPDATE 	tn
		SET		[CampusPersonsID]	=	MP.[CampusPersonsID],
				[ChangeFlag]		=	'S'
		FROM	Persons50 AS MP
				INNER JOIN PersonSalaryValue50 AS tn	ON	tn.[mapJobsID]		=	MP.[mapJobsID]
														AND	tn.[EmployersID]	=	MP.[EmployersID]
														AND	tn.[PersonsID]		=	MP.[PersonsID]
		WHERE	MP.[mapJobsID] = @intJobsID
		AND		MP.[ChangeFlag] = 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 12

				GOTO ERRORHANDLER
			END


		PRINT	'Updated CampusPersonsID PersonSalaryValue50'


		-- AppPersonCoverage50
		UPDATE 	tn
		SET		[CampusPersonsID]	=	MP.[CampusPersonsID],
				[ChangeFlag]		=	'S'
		FROM	Persons50 AS MP
				INNER JOIN AppPersonCoverage50 AS tn	ON	tn.[mapJobsID]		=	MP.[mapJobsID]
														AND	tn.[EmployersID]	=	MP.[EmployersID]
														AND	tn.[PersonsID]		=	MP.[PersonsID]
		WHERE	MP.[mapJobsID] = @intJobsID
		AND		MP.[ChangeFlag] = 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 13

				GOTO ERRORHANDLER
			END


		PRINT	'Updated CampusPersonsID AppPersonCoverage50'


		-- PendingPersCoverage50
		UPDATE 	tn
		SET		[CampusPersonsID]	=	MP.[CampusPersonsID],
				[ChangeFlag]		=	'S'
		FROM	Persons50 AS MP
				INNER JOIN PendingPersCoverage50 AS tn	ON	tn.[mapJobsID]		=	MP.[mapJobsID]
														AND	tn.[EmployersID]	=	MP.[EmployersID]
														AND	tn.[PersonsID]		=	MP.[PersonsID]
		WHERE	MP.[mapJobsID] = @intJobsID
		AND		MP.[ChangeFlag] = 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 14

				GOTO ERRORHANDLER
			END


		PRINT	'Updated CampusPersonsID PendingPersCoverage50'


		-- Dependents50
		UPDATE 	tn
		SET		[CampusPersonsID]	=	MP.[CampusPersonsID],
				[ChangeFlag]		=	'S'
		FROM	Persons50 AS MP
				INNER JOIN Dependents50 AS tn	ON	tn.[mapJobsID]		=	MP.[mapJobsID]
												AND	tn.[EmployersID]	=	MP.[EmployersID]
												AND	tn.[PersonsID]		=	MP.[PersonsID]
		WHERE	MP.[mapJobsID] = @intJobsID
		AND		MP.[ChangeFlag] = 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 15

				GOTO ERRORHANDLER
			END


		PRINT	'Updated CampusPersonsID Dependents50'


		-- PersonCOBCoverage50
		UPDATE 	tn
		SET		[CampusPersonsID]	=	MP.[CampusPersonsID],
				[ChangeFlag]		=	'S'
		FROM	Persons50 AS MP
				INNER JOIN PersonCOBCoverage50 AS tn	ON	tn.[mapJobsID]		=	MP.[mapJobsID]
														AND	tn.[EmployersID]	=	MP.[EmployersID]
														AND	tn.[PersonsID]		=	MP.[PersonsID]
		WHERE	MP.[mapJobsID] = @intJobsID
		AND		MP.[ChangeFlag] = 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 16

				GOTO ERRORHANDLER
			END


		PRINT	'Updated CampusPersonsID PersonCOBCoverage50'


		-- PersonSalaryIllustration50
		UPDATE 	tn
		SET		[CampusPersonsID]	=	MP.[CampusPersonsID],
				[ChangeFlag]		=	'S'
		FROM	Persons50 AS MP
				INNER JOIN PersonSalaryIllustration50 AS tn	ON	tn.[mapJobsID]		=	MP.[mapJobsID]
															AND	tn.[EmployersID]	=	MP.[EmployersID]
															AND	tn.[PersonsID]		=	MP.[PersonsID]
		WHERE	MP.[mapJobsID] = @intJobsID
		AND		MP.[ChangeFlag] = 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 17

				GOTO ERRORHANDLER
			END


		PRINT	'Update CampusPersonsID PersonSalaryIllustration50'


		-- BeneficiaryCoveragePercents50
		UPDATE 	tn
		SET		[CampusPersonsID]	=	MP.[CampusPersonsID],
				[ChangeFlag]		=	'S'
		FROM	Persons50 AS MP
				INNER JOIN BeneficiaryCoveragePercents50 AS tn	ON	tn.[mapJobsID]		=	MP.[mapJobsID]
																AND	tn.[EmployersID]	=	MP.[EmployersID]
																AND	tn.[PersonsID]		=	MP.[PersonsID]
		WHERE	MP.[mapJobsID] = @intJobsID
		AND		MP.[ChangeFlag] = 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 18

				GOTO ERRORHANDLER
			END


		PRINT	'Update CampusPersonsID BeneficiaryCoveragePercents50'


		-- DependentCOBCoverage50
		UPDATE 	tn
		SET		[CampusPersonsID]	=	MP.[CampusPersonsID],
				[ChangeFlag]		=	'S'
		FROM	Persons50 AS MP
				INNER JOIN DependentCOBCoverage50 AS tn	ON	tn.[mapJobsID]		=	MP.[mapJobsID]
														AND	tn.[PersonsID]		=	MP.[PersonsID]
		WHERE	MP.[mapJobsID] = @intJobsID
		AND		MP.[ChangeFlag] = 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 19

				GOTO ERRORHANDLER
			END


		PRINT	'Update CampusPersonsID DependentCOBCoverage50'


		-- PersonsLevelCoverage50
		UPDATE 	tn
		SET		[CampusPersonsID]	=	MP.[CampusPersonsID],
				[ChangeFlag]		=	'S'
		FROM	Persons50 AS MP
				INNER JOIN PersonsLevelCoverage50 AS tn	ON	tn.[mapJobsID]		=	MP.[mapJobsID]
														AND	tn.[EmployersID]	=	MP.[EmployersID]
														AND	tn.[PersonsID]		=	MP.[PersonsID]
		WHERE	MP.[mapJobsID] = @intJobsID
		AND		MP.[ChangeFlag] = 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20

				GOTO ERRORHANDLER
			END


		PRINT	'Update CampusPersonsID PersonsLevelCoverage50'


		-- NextYearSalaries50
		UPDATE 	tn
		SET		[CampusPersonsID]	=	MP.[CampusPersonsID],
				[ChangeFlag]		=	'S'
		FROM	Persons50 AS MP
				INNER JOIN NextYearSalaries50 AS tn	ON	tn.[mapJobsID]		=	MP.[mapJobsID]
													AND	tn.[EmployersID]	=	MP.[EmployersID]
													AND	tn.[PersonsID]		=	MP.[PersonsID]
		WHERE	MP.[mapJobsID] = @intJobsID
		AND		MP.[ChangeFlag] = 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 21

				GOTO ERRORHANDLER
			END


		PRINT	'Update CampusPersonsID NextYearSalaries50'
	

		/************************************************************
				Insert the Data into  -- PersonAdditionalInfo50 --
		************************************************************/
		INSERT	INTO PersonAdditionalInfo
				(
				[PersonsID],
				[EmployersID],
				[EthnicCode],
				[CitizenshipStatus],
				[HealthRelatedCode],
				[Height],
				[Weight],
				[SameMailingAddressFlag],
				[MailingAddress],
				[MailingAddress1],
				[MailingCity],
				[MailingState],
				[MailingZip],
				[MailingCounty],
				[MailingCountry],
				[DataChangeDate],
				[AuditLogonID]
				)
				(
				SELECT 	DISTINCT
						PAI.[CampusPersonsID],                                              -- [CampusPersonsID]
						PAI.[EmployersID],                                                  -- [EmployersID]
						PAI.[EthnicCode],                                                   -- [EthnicCode]
						PAI.[CitizenshipStatus],                                            -- [CitizenshipStatus]
						PAI.[HealthRelatedCode],                                            -- [HealthRelatedCode]
						PAI.[Height],                                                       -- [Height]
						PAI.[Weight],                                                       -- [Weight]
						PAI.[SameMailingAddressFlag],                                       -- [SameMailingAddressFlag]
						PAI.[MailingAddress],                                               -- [MailingAddress]
						PAI.[MailingAddress1],                                              -- [MailingAddress1]
						PAI.[MailingCity],                                                  -- [MailingCity]
						PAI.[MailingState],                                                 -- [MailingState]
						PAI.[MailingZip],                                                   -- [MailingZip]
						PAI.[MailingCounty],                                                -- [MailingCounty]
						PAI.[MailingCountry],                                               -- [MailingCountry]
						GETDATE(),                                               		-- [DataChangeDate]
						PAI.[AuditLogonID]                                                 -- [AuditLogonID]
				FROM 	PersonAdditionalInfo50 AS  PAI
						INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	PAI.[mapJobsID]
													AND	P.[EmployersID]	=	PAI.[EmployersID]
													AND	P.[PersonsID]	=	PAI.[PersonsID]
													AND	P.[ChangeFlag]	=	'I'
				WHERE	PAI.[mapJobsID] = @intJobsID
				AND		PAI.[CampusPersonsID] IS NOT NULL
				AND		ISNULL(PAI.[ChangeFlag], '') != 'I'
				)
				ORDER BY
						PAI.[CampusPersonsID]

		/************************************************************
			Insert PersonAdditionalInfo History
		************************************************************/
		SELECT	@mUpdateNumber = dual
		FROM	dual

		INSERT	INTO PersonAdditionalInfoHistory
				(
				[PersonsID],
				[EmployersID],
				[EthnicCode],
				[CitizenshipStatus],
				[HealthRelatedCode],
				[Height],
				[Weight],
				[SameMailingAddressFlag],
				[MailingAddress],
				[MailingAddress1],
				[MailingCity],
				[MailingState],
				[MailingZip],
				[MailingCounty],
				[MailingCountry],
				[DataChangeDate],
				[AuditLogonID],
				[UpdateNumber],
				[HistoryDataChangeDate]
				)
				(
				SELECT 	DISTINCT
						PAI.[CampusPersonsID],                                              -- [CampusPersonsID]
						PAI.[EmployersID],                                                  -- [EmployersID]
						PAI.[EthnicCode],                                                   -- [EthnicCode]
						PAI.[CitizenshipStatus],                                            -- [CitizenshipStatus]
						PAI.[HealthRelatedCode],                                            -- [HealthRelatedCode]
						PAI.[Height],                                                       -- [Height]
						PAI.[Weight],                                                       -- [Weight]
						PAI.[SameMailingAddressFlag],                                       -- [SameMailingAddressFlag]
						PAI.[MailingAddress],                                               -- [MailingAddress]
						PAI.[MailingAddress1],                                              -- [MailingAddress1]
						PAI.[MailingCity],                                                  -- [MailingCity]
						PAI.[MailingState],                                                 -- [MailingState]
						PAI.[MailingZip],                                                   -- [MailingZip]
						PAI.[MailingCounty],                                                -- [MailingCounty]
						PAI.[MailingCountry],                                               -- [MailingCountry]
						GETDATE(),                                               			-- [DataChangeDate]
						PAI.[AuditLogonID],                                                 -- [AuditLogonID]
						@mUpdateNumber,														-- [UpdateNumber]
						getdate()															-- [HistoryDataChangeDate]
						
				FROM 	PersonAdditionalInfo50 AS  PAI
						INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	PAI.[mapJobsID]
													AND	P.[EmployersID]	=	PAI.[EmployersID]
													AND	P.[PersonsID]	=	PAI.[PersonsID]
													AND	P.[ChangeFlag]	=	'I'
				WHERE	PAI.[mapJobsID] = @intJobsID
				AND		PAI.[CampusPersonsID] IS NOT NULL
				AND		ISNULL(PAI.[ChangeFlag], '') != 'I'
				)
				ORDER BY
						PAI.[CampusPersonsID]

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 22

				GOTO ERRORHANDLER
			END


		PRINT	'Inserted PersonAdditionalInfo'


		/******************************************************************
				Update PersonAdditionalInfo50.ChangeFlag to insert
		*******************************************************************/
		UPDATE	tn
		SET		[ChangeFlag] = 'I'
		FROM	PersonAdditionalInfo50 AS tn
				INNER JOIN PersonAdditionalInfo AS PAI	ON	PAI.[EmployersID]	=	tn.[EmployersID]
														AND	PAI.[PersonsID]		=	ISNULL(tn.[CampusPersonsID], 0)
		WHERE	tn.[mapJobsID] = @intJobsID
		AND		ISNULL(tn.[ChangeFlag], '') != 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 23

				GOTO ERRORHANDLER
			END


		PRINT	'Update PersonAdditionalInfo50.ChangeFlag to insert'


		/************************************************************
				Insert the Data into  PersonInfoValue Campus
		************************************************************/
		INSERT	INTO PersonInfoValue
				(
				[PersonsID],
				[EmployersID],
				[InfoField1],
				[InfoField2],
				[InfoField3],
				[InfoField4],
				[InfoField5],
				[InfoField6],
				[InfoField7],
				[InfoField8],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID]
				)
				(
				SELECT 	DISTINCT
						PIV.[CampusPersonsID],                                              -- [CampusPersonsID]
						PIV.[EmployersID],                                                  -- [EmployersID]
						PIV.[InfoField1],                                                   -- [InfoField1]
						PIV.[InfoField2],                                                   -- [InfoField2]
						PIV.[InfoField3],                                                   -- [InfoField3]
						PIV.[InfoField4],                                                   -- [InfoField4]
						PIV.[InfoField5],                                                   -- [InfoField5]
						PIV.[InfoField6],                                                   -- [InfoField6]
						PIV.[InfoField7],                                                   -- [InfoField7]
						PIV.[InfoField8],                                                   -- [InfoField8]
						PIV.[EmployerKey],                                                  -- [EmployerKey]
						GETDATE(),                                               			-- [DataChangeDate]
						PIV.[AuditLogonID]                                                 -- [AuditLogonID]
				FROM 	PersonInfoValue50 AS PIV
						INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	PIV.[mapJobsID]
													AND	P.[EmployersID]	=	PIV.[EmployersID]
													AND	P.[PersonsID]	=	PIV.[PersonsID]
													AND	P.[ChangeFlag]	=	'I'
				WHERE	PIV.[mapJobsID] = @intJobsID
				AND		PIV.[CampusPersonsID] IS NOT NULL
				AND		ISNULL(PIV.[ChangeFlag], '') != 'I'
				)
				ORDER BY
						PIV.[CampusPersonsID]

		/************************************************************
				Insert the Data into  PersonInfoValueHistory
		************************************************************/
		SELECT	@mUpdateNumber = dual
		FROM	dual

		INSERT	INTO PersonInfoValueHistory
				(
				[PersonsID],
				[EmployersID],
				[InfoField1],
				[InfoField2],
				[InfoField3],
				[InfoField4],
				[InfoField5],
				[InfoField6],
				[InfoField7],
				[InfoField8],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[UpdateNumber],
				[HistoryDataChangeDate]
				)
				(
				SELECT 	DISTINCT
						PIV.[CampusPersonsID],                                              -- [CampusPersonsID]
						PIV.[EmployersID],                                                  -- [EmployersID]
						PIV.[InfoField1],                                                   -- [InfoField1]
						PIV.[InfoField2],                                                   -- [InfoField2]
						PIV.[InfoField3],                                                   -- [InfoField3]
						PIV.[InfoField4],                                                   -- [InfoField4]
						PIV.[InfoField5],                                                   -- [InfoField5]
						PIV.[InfoField6],                                                   -- [InfoField6]
						PIV.[InfoField7],                                                   -- [InfoField7]
						PIV.[InfoField8],                                                   -- [InfoField8]
						PIV.[EmployerKey],                                                  -- [EmployerKey]
						GETDATE(),                                               			-- [DataChangeDate]
						PIV.[AuditLogonID],                                                 -- [AuditLogonID]
						@mUpdateNumber,														-- [UpdateNumber]
						getdate()															-- [HistoryDataChangeDate]
				FROM 	PersonInfoValue50 AS PIV
						INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	PIV.[mapJobsID]
													AND	P.[EmployersID]	=	PIV.[EmployersID]
													AND	P.[PersonsID]	=	PIV.[PersonsID]
													AND	P.[ChangeFlag]	=	'I'
				WHERE	PIV.[mapJobsID] = @intJobsID
				AND		PIV.[CampusPersonsID] IS NOT NULL
				AND		ISNULL(PIV.[ChangeFlag], '') != 'I'
				)
				ORDER BY
						PIV.[CampusPersonsID]

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 24

				GOTO ERRORHANDLER
			END


		PRINT	'Inserted PersonInfoValue'


		/******************************************************************
				Update PersonInfoValue50.ChangeFlag to insert
		*******************************************************************/
		UPDATE	tn
		SET		[ChangeFlag] = 'I'
		FROM	PersonInfoValue50 AS tn
				INNER JOIN PersonInfoValue AS PIV	ON	PIV.[EmployersID]	=	tn.[EmployersID]
													AND	PIV.[PersonsID]		=	ISNULL(tn.[CampusPersonsID], 0)
		WHERE	tn.[mapJobsID] = @intJobsID
		AND		ISNULL(tn.[ChangeFlag], '') != 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 25

				GOTO ERRORHANDLER
			END


		PRINT	'Update PersonInfoValue50.ChangeFlag to insert'


		/************************************************************
				Insert the Data into  PersonOrgDateValue
		************************************************************/
		INSERT	INTO PersonOrgDateValue
				(
				[PersonsID],
				[EmployersID],
				[OrgDate1],
				[OrgDate2],
				[OrgDate3],
				[OrgDate4],
				[OrgDate5],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID]
				)
				(
				SELECT DISTINCT
						PODV.[CampusPersonsID],                                              -- [CampusPersonsID]
						PODV.[EmployersID],                                                  -- [EmployersID]
						PODV.[OrgDate1],                                                     -- [OrgDate1]
						PODV.[OrgDate2],                                                     -- [OrgDate2]
						PODV.[OrgDate3],                                                     -- [OrgDate3]
						PODV.[OrgDate4],                                                     -- [OrgDate4]
						PODV.[OrgDate5],                                                     -- [OrgDate5]
						PODV.[EmployerKey],                                                  -- [EmployerKey]
						GETDATE(),                                               			-- [DataChangeDate]
						PODV.[AuditLogonID]                                                 -- [AuditLogonID]
				FROM 	PersonOrgDateValue50 AS PODV
						INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	PODV.[mapJobsID]
													AND	P.[EmployersID]	=	PODV.[EmployersID]
													AND	P.[PersonsID]	=	PODV.[PersonsID]
													AND	P.[ChangeFlag]	=	'I'
				WHERE	PODV.[mapJobsID] = @intJobsID
				AND		PODV.[CampusPersonsID] IS NOT NULL
				AND		ISNULL(PODV.[ChangeFlag], '') != 'I'
				)
				ORDER BY
						PODV.[CampusPersonsID]


		/************************************************************
				Insert the Data into  PersonOrgDateValueHistory
		************************************************************/
		SELECT	@mUpdateNumber = dual
		FROM	dual

		INSERT	INTO PersonOrgDateValueHistory
				(
				[PersonsID],
				[EmployersID],
				[OrgDate1],
				[OrgDate2],
				[OrgDate3],
				[OrgDate4],
				[OrgDate5],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[UpdateNumber],
				[HistoryDataChangeDate]
				)
				(
				SELECT DISTINCT
						PODV.[CampusPersonsID],                                              -- [CampusPersonsID]
						PODV.[EmployersID],                                                  -- [EmployersID]
						PODV.[OrgDate1],                                                     -- [OrgDate1]
						PODV.[OrgDate2],                                                     -- [OrgDate2]
						PODV.[OrgDate3],                                                     -- [OrgDate3]
						PODV.[OrgDate4],                                                     -- [OrgDate4]
						PODV.[OrgDate5],                                                     -- [OrgDate5]
						PODV.[EmployerKey],                                                  -- [EmployerKey]
						GETDATE(),                                               			-- [DataChangeDate]
						PODV.[AuditLogonID],                                                 -- [AuditLogonID]
						@mUpdateNumber,														-- [UpdateNumber]
						getdate()															-- [HistoryDataChangeDate]
				FROM 	PersonOrgDateValue50 AS PODV
						INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	PODV.[mapJobsID]
													AND	P.[EmployersID]	=	PODV.[EmployersID]
													AND	P.[PersonsID]	=	PODV.[PersonsID]
													AND	P.[ChangeFlag]	=	'I'
				WHERE	PODV.[mapJobsID] = @intJobsID
				AND		PODV.[CampusPersonsID] IS NOT NULL
				AND		ISNULL(PODV.[ChangeFlag], '') != 'I'
				)
				ORDER BY
						PODV.[CampusPersonsID]

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 26

				GOTO ERRORHANDLER
			END


		PRINT	'Inserted PersonOrgDateValue'


		/******************************************************************
				Update PersonOrgDateValue50.ChangeFlag to insert
		*******************************************************************/
		UPDATE	tn
		SET		[ChangeFlag] = 'I'
		FROM	PersonOrgDateValue50 AS tn
				INNER JOIN PersonOrgDateValue AS PODV	ON	PODV.[EmployersID]	=	tn.[EmployersID]
														AND	PODV.[PersonsID]	=	ISNULL(tn.[CampusPersonsID], 0)
		WHERE	tn.[mapJobsID] = @intJobsID
		AND		ISNULL(tn.[ChangeFlag], '') != 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 27

				GOTO ERRORHANDLER
			END


		PRINT	'Update PersonOrgDateValue50.ChangeFlag to insert'


		/************************************************************
				Insert the Data into  PersonOrgValue
		************************************************************/
		INSERT	INTO PersonOrgValue(
				[PersonsID],
				[EmployersID],
				[OrgField1ID],
				[OrgField2ID],
				[OrgField3ID],
				[OrgField4ID],
				[OrgField5ID],
				[OrgField6ID],
				[OrgField7ID],
				[OrgField8ID],
				[OrgField9ID],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID]
				)
				(
				SELECT DISTINCT
						POV.[CampusPersonsID],                                              -- [CampusPersonsID]
						POV.[EmployersID],                                                  -- [EmployersID]
						POV.[OrgField1ID],                                                  -- [OrgField1ID]
						POV.[OrgField2ID],                                                  -- [OrgField2ID]
						POV.[OrgField3ID],                                                  -- [OrgField3ID]
						POV.[OrgField4ID],                                                  -- [OrgField4ID]
						POV.[OrgField5ID],                                                  -- [OrgField5ID]
						POV.[OrgField6ID],                                                  -- [OrgField6ID]
						POV.[OrgField7ID],                                                  -- [OrgField7ID]
						POV.[OrgField8ID],                                                  -- [OrgField8ID]
						POV.[OrgField9ID],                                                  -- [OrgField9ID]
						POV.[EmployerKey],                                                  -- [EmployerKey]
						GETDATE(),                                               			-- [DataChangeDate]
						P.[AuditLogonID]                                                 -- [AuditLogonID]
				FROM 	PersonOrgValue50 AS POV
						INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	POV.[mapJobsID]
													AND	P.[EmployersID]	=	POV.[EmployersID]
													AND	P.[PersonsID]	=	POV.[PersonsID]
													AND	P.[ChangeFlag]	=	'I'
				WHERE	POV.[mapJobsID] = @intJobsID
				AND		POV.[CampusPersonsID] IS NOT NULL
				AND		ISNULL(POV.[ChangeFlag], '') != 'I'
				)
				ORDER BY
						POV.[CampusPersonsID]


		/************************************************************
				Insert the Data into  PersonOrgValueHistory
		************************************************************/
		SELECT	@mUpdateNumber = dual
		FROM	dual

		INSERT	INTO PersonOrgValueHistory (
				[PersonsID],
				[EmployersID],
				[OrgField1ID],
				[OrgField2ID],
				[OrgField3ID],
				[OrgField4ID],
				[OrgField5ID],
				[OrgField6ID],
				[OrgField7ID],
				[OrgField8ID],
				[OrgField9ID],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[UpdateNumber],
				[HistoryDataChangeDate]
				)
				(
				SELECT DISTINCT
						POV.[CampusPersonsID],                                              -- [CampusPersonsID]
						POV.[EmployersID],                                                  -- [EmployersID]
						POV.[OrgField1ID],                                                  -- [OrgField1ID]
						POV.[OrgField2ID],                                                  -- [OrgField2ID]
						POV.[OrgField3ID],                                                  -- [OrgField3ID]
						POV.[OrgField4ID],                                                  -- [OrgField4ID]
						POV.[OrgField5ID],                                                  -- [OrgField5ID]
						POV.[OrgField6ID],                                                  -- [OrgField6ID]
						POV.[OrgField7ID],                                                  -- [OrgField7ID]
						POV.[OrgField8ID],                                                  -- [OrgField8ID]
						POV.[OrgField9ID],                                                  -- [OrgField9ID]
						POV.[EmployerKey],                                                  -- [EmployerKey]
						GETDATE(),                                               			-- [DataChangeDate]
						P.[AuditLogonID],                                                   -- [AuditLogonID]
						@mUpdateNumber,														-- [UpdateNumber]
						getdate()															-- [HistoryDataChangeDate]
				FROM 	PersonOrgValue50 AS POV
						INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	POV.[mapJobsID]
													AND	P.[EmployersID]	=	POV.[EmployersID]
													AND	P.[PersonsID]	=	POV.[PersonsID]
													AND	P.[ChangeFlag]	=	'I'
				WHERE	POV.[mapJobsID] = @intJobsID
				AND		POV.[CampusPersonsID] IS NOT NULL
				AND		ISNULL(POV.[ChangeFlag], '') != 'I'
				)
				ORDER BY
						POV.[CampusPersonsID]

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 28

				GOTO ERRORHANDLER
			END


		PRINT	'Inserted PersonOrgValue'


		/******************************************************************
				Update PersonOrgValue50.ChangeFlag to insert
		*******************************************************************/
		UPDATE	tn
		SET		[ChangeFlag] = 'I'
		FROM	PersonOrgValue50 AS tn
				INNER JOIN PersonOrgValue AS POV	ON	POV.[EmployersID]	=	tn.[EmployersID]
													AND	POV.[PersonsID]		=	ISNULL(tn.[CampusPersonsID], 0)
		WHERE	tn.[mapJobsID] = @intJobsID
		AND		ISNULL(tn.[ChangeFlag], '') != 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 29

				GOTO ERRORHANDLER
			END


		PRINT	'Update PersonOrgValue50.ChangeFlag to insert'


		/************************************************************
				Insert the Data into  PersonSalaryValue
		************************************************************/
		INSERT	INTO PersonSalaryValue(
				[PersonsID],
				[EmployersID],
				[Salary1Value],
				[Salary2Value],
				[Salary3Value],
				[Salary4Value],
				[Salary5Value],
				[Salary6Value],
				[Salary7Value],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID]
				)
				(
				SELECT DISTINCT
						PSV.[CampusPersonsID],                                              -- [CampusPersonsID]
						PSV.[EmployersID],                                                  -- [EmployersID]
						PSV.[Salary1Value],                                                 -- [Salary1Value]
						PSV.[Salary2Value],                                                 -- [Salary2Value]
						PSV.[Salary3Value],                                                 -- [Salary3Value]
						PSV.[Salary4Value],                                                 -- [Salary4Value]
						PSV.[Salary5Value],                                                 -- [Salary5Value]
						PSV.[Salary6Value],                                                 -- [Salary6Value]
						PSV.[Salary7Value],                                                 -- [Salary7Value]
						PSV.[EmployerKey],                                                  -- [EmployerKey]
						GETDATE(),                                               			-- [DataChangeDate]
						PSV.[AuditLogonID]                                                 -- [AuditLogonID]
				FROM 	PersonSalaryValue50 AS PSV
						INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	PSV.[mapJobsID]
													AND	P.[EmployersID]	=	PSV.[EmployersID]
													AND	P.[PersonsID]	=	PSV.[PersonsID]
													AND	P.[ChangeFlag]	=	'I'
				WHERE	PSV.[mapJobsID] = @intJobsID
				AND		PSV.[CampusPersonsID] IS NOT NULL
				AND		ISNULL(PSV.[ChangeFlag], '') != 'I'
				)
				ORDER BY
						PSV.[CampusPersonsID]

		/************************************************************
				Insert the Data into  PersonSalaryValueHistory
		************************************************************/
		SELECT	@mUpdateNumber = dual
		FROM	dual

		INSERT	INTO PersonSalaryValueHistory (
				[PersonsID],
				[EmployersID],
				[Salary1Value],
				[Salary2Value],
				[Salary3Value],
				[Salary4Value],
				[Salary5Value],
				[Salary6Value],
				[Salary7Value],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[UpdateNumber],
				[HistoryDataChangeDate]
				)
				(
				SELECT DISTINCT
						PSV.[CampusPersonsID],                                              -- [CampusPersonsID]
						PSV.[EmployersID],                                                  -- [EmployersID]
						PSV.[Salary1Value],                                                 -- [Salary1Value]
						PSV.[Salary2Value],                                                 -- [Salary2Value]
						PSV.[Salary3Value],                                                 -- [Salary3Value]
						PSV.[Salary4Value],                                                 -- [Salary4Value]
						PSV.[Salary5Value],                                                 -- [Salary5Value]
						PSV.[Salary6Value],                                                 -- [Salary6Value]
						PSV.[Salary7Value],                                                 -- [Salary7Value]
						PSV.[EmployerKey],                                                  -- [EmployerKey]
						GETDATE(),                                               			-- [DataChangeDate]
						PSV.[AuditLogonID],	                                                -- [AuditLogonID]
						@mUpdateNumber,														-- [UpdateNumber]
						getdate()															-- [HistoryDataChangeDate]
				FROM 	PersonSalaryValue50 AS PSV
						INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	PSV.[mapJobsID]
													AND	P.[EmployersID]	=	PSV.[EmployersID]
													AND	P.[PersonsID]	=	PSV.[PersonsID]
													AND	P.[ChangeFlag]	=	'I'
				WHERE	PSV.[mapJobsID] = @intJobsID
				AND		PSV.[CampusPersonsID] IS NOT NULL
				AND		ISNULL(PSV.[ChangeFlag], '') != 'I'
				)
				ORDER BY
						PSV.[CampusPersonsID]

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 30

				GOTO ERRORHANDLER
			END


		PRINT	'Inserted PersonSalaryValue'


		/******************************************************************
				Update PersonSalaryValue50.ChangeFlag to insert
		*******************************************************************/
		UPDATE	tn
		SET		[ChangeFlag] = 'I'
		FROM	PersonSalaryValue50 AS tn
				INNER JOIN PersonSalaryValue AS PSV	ON	PSV.[EmployersID]	=	tn.[EmployersID]
													AND	PSV.[PersonsID]		=	ISNULL(tn.[CampusPersonsID], 0)
		WHERE	tn.[mapJobsID] = @intJobsID
		AND		ISNULL(tn.[ChangeFlag], '') != 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 31

				GOTO ERRORHANDLER
			END


		PRINT	'Update PersonSalaryValue50.ChangeFlag to insert'


		/************************************************************
				Get UpdateNumber value
		************************************************************/
		SELECT	@mUpdateNumber = dual
		FROM	dual


		PRINT	'Get UpdateNumber value'


		/************************************************************
				Insert the PERSONHISTORY Data into Campus
		************************************************************/
		INSERT	INTO PersonsHistory(
				[PersonsID],
				[EmployersID],
				[EmployersLocationID],
				[MapperID],
				[eeSalutationID],
				[FirstName],
				[MiddleName],
				[LastName],
				[NameSuffix],
				[eeGenderID],
				[SSN],
				[TaxID],
				[DateOfBirth],
				[BirthState],
				[eeMaritalStatusID],
				[Title],
				[Department],
				[Address],
				[Address2],
				[City],
				[State],
				[Zip],
				[County],
				[Country],
				[HomePhone],
				[WorkPhone],
				[CellularPhone],
				[Fax],
				[Email],
				[OccupationCode],
				[OverrideEligibilityFlag],
				[OverrideZip],
				[OverrideState],
				[HandiCapStatus],
				[eeClassID],
				[PreviouseeClassID],
				[eePersonStatusID],
				[PayCycleID],
				[HoursWorkedPerWeek],
				[PayCheckFreq],
				[HireDate],
				[LocationChangeDate],
				[AddressChangeDate],
				[AdjustedHireDate],
				[TerminationDate],
				[LastTerminationDate],
				[RetirementDate],
				[LeaveofAbsenceDate],
				[LeaveofAbsenceReturnDate],
				[LTDDate],
				[LTDReturnDate],
				[DeathDate],
				[ClassDate],
				[UserName],
				[LogonID],
				[EmployerKey],
				[LeaveOfAbsenceReason],
				[TerminationReason],
				[MedicareABeginDate],
				[MedicareAEndDate],
				[MedicareBBegindate],
				[MedicareBEndDate],
				[MedicareNumber],
				[MedicareReason],
				[HCEFlag],
				[SSNFlag],
				[IVRPin],
				[EmployeeID],
				[DataChangeDate],
				[AuditLogonID],
				[UpdateNumber],
				[HistoryDataChangeDate]
				)
				(
				SELECT 	DISTINCT
						P.[PersonsID],                                              -- [PersonsID]
						P.[EmployersID],                                                  -- [EmployersID]
						P.[EmployersLocationID],                                          -- [EmployersLocationID]
						P.[MapperID],                                                     -- [MapperID]
						P.[eeSalutationID],                                               -- [eeSalutationID]
						P.[FirstName],                                                    -- [FirstName]
						P.[MiddleName],                                                   -- [MiddleName]
						P.[LastName],                                                     -- [LastName]
						P.[NameSuffix],                                                   -- [NameSuffix]
						P.[eeGenderID],                                                   -- [eeGenderID]
						P.[SSN],                                                          -- [SSN]
						P.[TaxID],                                                        -- [TaxID]
						P.[DateOfBirth],                                                  -- [DateOfBirth]
						P.[BirthState],                                                   -- [BirthState]
						P.[eeMaritalStatusID],                                            -- [eeMaritalStatusID]
						P.[Title],                                                        -- [Title]
						P.[Department],                                                   -- [Department]
						P.[Address],                                                      -- [Address]
						P.[Address2],                                                     -- [Address2]
						P.[City],                                                         -- [City]
						P.[State],                                                        -- [State]
						P.[Zip],                                                          -- [Zip]
						P.[County],                                                       -- [County]
						P.[Country],                                                      -- [Country]
						P.[HomePhone],                                                    -- [HomePhone]
						P.[WorkPhone],                                                    -- [WorkPhone]
						P.[CellularPhone],                                                -- [CellularPhone]
						P.[Fax],                                                          -- [Fax]
						P.[Email],                                                        -- [Email]
						P.[OccupationCode],                                               -- [OccupationCode]
						P.[OverrideEligibilityFlag],                                      -- [OverrideEligibilityFlag]
						P.[OverrideZip],                                                  -- [OverrideZip]
						P.[OverrideState],                                                -- [OverrideState]
						P.[HandiCapStatus],                                               -- [HandiCapStatus]
						P.[eeClassID],                                                    -- [eeClassID]
						P.[PreviouseeClassID],                                            -- [PreviouseeClassID]
						P.[eePersonStatusID],                                             -- [eePersonStatusID]
						P.[PayCycleID],                                                   -- [PayCycleID]
						P.[HoursWorkedPerWeek],                                           -- [HoursWorkedPerWeek]
						P.[PayCheckFreq],                                                 -- [PayCheckFreq]
						P.[HireDate],                                                     -- [HireDate]
						P.[LocationChangeDate],                                           -- [LocationChangeDate]
						P.[AddressChangeDate],                                            -- [AddressChangeDate]
						P.[AdjustedHireDate],                                             -- [AdjustedHireDate]
						P.[TerminationDate],                                              -- [TerminationDate]
						P.[LastTerminationDate],                                          -- [LastTerminationDate]
						P.[RetirementDate],                                               -- [RetirementDate]
						P.[LeaveofAbsenceDate],                                           -- [LeaveofAbsenceDate]
						P.[LeaveofAbsenceReturnDate],                                     -- [LeaveofAbsenceReturnDate]
						P.[LTDDate],                                                      -- [LTDDate]
						P.[LTDReturnDate],                                                -- [LTDReturnDate]
						P.[DeathDate],                                                    -- [DeathDate]
						P.[ClassDate],                                                    -- [ClassDate]
						P.[UserName],                                                     -- [UserName]
						P.[LogonID],                                                      -- [LogonID]
						P.[EmployerKey],                                                  -- [EmployerKey]
						P.[LeaveOfAbsenceReason],                                         -- [LeaveOfAbsenceReason]
						P.[TerminationReason],                                            -- [TerminationReason]
						P.[MedicareABeginDate],                                           -- [MedicareABeginDate]
						P.[MedicareAEndDate],                                             -- [MedicareAEndDate]
						P.[MedicareBBegindate],                                           -- [MedicareBBegindate]
						P.[MedicareBEndDate],                                             -- [MedicareBEndDate]
						P.[MedicareNumber],                                               -- [MedicareNumber]
						P.[MedicareReason],                                               -- [MedicareReason]
						P.[HCEFlag],                                                      -- [HCEFlag]
						P.[SSNFlag],                                                      -- [SSNFlag]
						P.[IVRPin],                                                       -- [IVRPin]
						P.[EmployeeID],													  -- [EmployeeID]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                 -- [AuditLogonID]
						@mUpdateNumber,
						GETDATE()
				FROM 	Persons P 
				WHERE	P.[EmployersID] = @intEmployersID
				)
				ORDER BY
						P.[PersonsID]


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 93

				GOTO ERRORHANDLER
			END


		PRINT	'Inserted PersonsHistory'


		UPDATE	dual
		SET		dual	=	@mUpdateNumber + .0001


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 32

				GOTO ERRORHANDLER
			END


		PRINT	'Updated dual'
	END
	

SET		@Range = 
			(
				SELECT 	COUNT(*)
				FROM	AppPersonCoverage50
				WHERE	[mapJobsID] = @intJobsID
				AND		ISNULL([ChangeFlag], '') = 'S'
			)


IF @Range > 0
	BEGIN
		/******************************************************************
				Set up AppPersonRecordID,  CampusPersonsCoverageID in 
				AppPersonCoverage50 for records that are going to be inserted 
				starting with 1.
		*******************************************************************/
		create table #tmp1
			  (
				[id_num] 			int 	IDENTITY(1, 1),
				[CampusPersonsID]	int,
				[ProductsID]		int
			  )


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 94

				GOTO ERRORHANDLER
			END


		PRINT	'create table #tmp1'

		INSERT	INTO #tmp1
				(
					[CampusPersonsID],
					[ProductsID]
				)

		SELECT	APC.[CampusPersonsID],
				APC.[ProductsID]
		FROM	AppPersonCoverage50 AS APC
		WHERE	APC.[mapJobsID] = @intJobsID
		ORDER BY
				[CampusPersonsID],
				[ProductsID]


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 95

				GOTO ERRORHANDLER
			END


		PRINT	'INSERT	INTO #tmp1'


		DECLARE	@iMaxPCID		int
		DECLARE	@iMaxAppPCID	int


		EXEC dbo.stp_S_NewID	@FieldID 			= 	3,
								@Range 				= 	@Range,
								@PersonsID 			= 	0,
								@ProductsID 		= 	0,
								@EmployersID 		= 	0,
								@DependentsID 		= 	0,
								@PersonsCoverageID 	= 	0,
								@AuditLogonID 		= 	@AuditLogonID,
								@StartID 			= 	@StartID	OUTPUT,
								@EndID 				= 	@EndID		OUTPUT

		SET @iMaxAppPCID = @StartID - 1


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 33

				GOTO ERRORHANDLER
			END


		PRINT	'stp_S_NewID	Get @iMaxAppPCID'


		EXEC dbo.stp_S_NewID	@FieldID 			= 	2,
								@Range 				= 	@Range,
								@PersonsID 			= 	0,
								@ProductsID 		= 	0,
								@EmployersID 		= 	0,
								@DependentsID 		= 	0,
								@PersonsCoverageID 	= 	0,
								@AuditLogonID 		= 	@AuditLogonID,
								@StartID 			= 	@StartID	OUTPUT,
								@EndID 				= 	@EndID		OUTPUT

		SET @iMaxPCID = @StartID - 1


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 96

				GOTO ERRORHANDLER
			END


		PRINT	'stp_S_NewID	Get @iMaxPCID'


		/*
		SELECT 	@iMaxAppPCID = MAX(AppPersonRecordID) + 1
		FROM 	AppPersonCoverage			

		EXEC [stp_MaxPersonCoverageID_CYSave] @iMaxPCID OUTPUT

		PRINT	'stp_MaxPersonCoverageID_CYSave	@iMaxPCID'
		*/

		UPDATE	APC
		SET		[AppPersonRecordID] 		= 	t.[id_num] + @iMaxAppPCID,
				[CampusPersonsCoverageID] 	= 	t.[id_num] + @iMaxPCID
		FROM	AppPersonCoverage50 AS APC
				INNER JOIN #tmp1 AS t	ON	t.[CampusPersonsID]		=	APC.[CampusPersonsID]
										AND	t.[ProductsID]			=	APC.[ProductsID]
		WHERE	APC.[mapJobsID] = @intJobsID


		PRINT	'Update MaxPersonCoverageID'


		DROP TABLE #tmp1


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 34

				GOTO ERRORHANDLER
			END


		PRINT	'DROP TABLE #tmp1'


		/************************************************************
				Update PendingPersCoverage50 table
		************************************************************/
		UPDATE	PPC
		SET		CampusPersonsCoverageID 	= 	APC.[CampusPersonsCoverageID],
				AppPersonRecordID 			= 	APC.[AppPersonRecordID],
				[ChangeFlag]				=	'S'
		FROM	PendingPersCoverage50 AS PPC
				INNER JOIN AppPersonCoverage50 AS APC 	ON	APC.[mapJobsID] 			= 	PPC.[mapJobsID]
														AND	APC.[EmployersID]			=	PPC.[EmployersID]
														AND	APC.[PersonsCoverageID] 	= 	PPC.[PersonsCoverageID]
		WHERE	PPC.[mapJobsID] = @intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 35

				GOTO ERRORHANDLER
			END


		PRINT	'Updated CampusPersonsCoverageID & AppPersonRecordID for PendingPersCoverage50 table'


		/************************************************************
				Update PendingPersCoverage50 table
		************************************************************/
		UPDATE	PPC
		SET		CampusPersonsCoverageID 	= 	APC.[CampusPersonsCoverageID],
				AppPersonRecordID 			= 	APC.[AppPersonRecordID],
				[ChangeFlag]				=	'S'
		FROM	PendingPersCoverage50 AS PPC
				INNER JOIN AppPersonCoverage50 AS APC 	ON	APC.[mapJobsID] 	= 	PPC.[mapJobsID]
														AND	APC.[EmployersID]	=	PPC.[EmployersID]
														AND	APC.[PersonsID] 	= 	PPC.[PersonsID]
														AND	APC.[ProductsID] 	= 	PPC.[ProductsID]
		WHERE	PPC.[mapJobsID] = @intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 36

				GOTO ERRORHANDLER
			END


		PRINT	'Updated CampusPersonsCoverageID & AppPersonRecordID for PendingPersCoverage50 table 2'


		/************************************************************
				Update AppDependentCoverage50 table
		************************************************************/
		UPDATE	PPC
		SET		[CampusPersonsCoverageID] 	= 	APC.[CampusPersonsCoverageID],
				[AppPersonRecordID] 		= 	APC.[AppPersonRecordID],
				[ChangeFlag]				=	'S'
		FROM	AppDependentCoverage50 AS PPC
				INNER JOIN AppPersonCoverage50 AS APC 	ON	APC.[mapJobsID] 			= 	PPC.[mapJobsID]
														AND	APC.[EmployersID]			=	PPC.[EmployersID]
														AND	APC.[PersonsCoverageID] 	= 	PPC.[PersonsCoverageID]
		WHERE	PPC.[mapJobsID] = @intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 37

				GOTO ERRORHANDLER
			END


		PRINT	'Updated CampusPersonsCoverageID & AppPersonRecordID for AppDependentCoverage50 table'


		/************************************************************
				Update PersonsLevelCoverage50 table
		************************************************************/
		UPDATE	PPC
		SET		CampusPersonsCoverageID 	= 	APC.[CampusPersonsCoverageID],
				[ChangeFlag]				=	'S'

		FROM	PersonsLevelCoverage50 AS PPC
				INNER JOIN AppPersonCoverage50 AS APC 	ON	APC.[mapJobsID] 			= 	PPC.[mapJobsID]
														AND	APC.[EmployersID]			=	PPC.[EmployersID]
														AND	APC.[PersonsCoverageID] 	= 	PPC.[PersonsCoverageID]
		WHERE	PPC.[mapJobsID] = @intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 38

				GOTO ERRORHANDLER
			END


		PRINT	'Updated CampusPersonsCoverageID for PersonsLevelCoverage50 table'


		/************************************************************
				Insert the APPPERSONCOVERAGE Data into Campus
		************************************************************/
		/******************************************************************
				Disable all trigger on AppPersonCoverage
		*******************************************************************/
		IF(@intTriggerByPassOn = 0)
		BEGIN
			ALTER TABLE AppPersonCoverage
				DISABLE TRIGGER 
					ALL
		END		


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 39

				GOTO ERRORHANDLER
			END


		PRINT	'Disable all trigger on AppPersonCoverage'


		/******************************************************************
				Disable all trigger on PersonCoverage
		*******************************************************************/
		IF(@intTriggerByPassOn = 0)
		BEGIN
			ALTER TABLE PersonCoverage
				DISABLE TRIGGER 
					ALL
		END			


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 39

				GOTO ERRORHANDLER
			END


		PRINT	'Disable all trigger on PersonCoverage'


		/************************************************************
				Insert Data into  AppPersonCoverage
		************************************************************/
		INSERT	INTO AppPersonCoverage
				(
				[AppPersonRecordID],
				[PersonsCoverageID],
				[PersonsID],
				[ProductsID],
				[OptionsID],
				[EmployersID],
				[eeCoverageLevelsID],
				[CoverageBeginDate],
				[CoverageChangeDate],
				[CoverageEndDate],
				[TerminationAssignmentDate],
				[ProductStartDate],
				[CarrierStartDate],
				[CarrierTerminationDate],
				[ProdOptCovTerminationDate],
				[CoverageCostChangeDate],
				[PseudoSSN],
				[eeElectionTypeID],
				[eeEventID],
				[EventDate],
				[PCPName1],
				[PCPName2],
				[EstPCP1Patient],
				[EstPCP2Patient],
				[AssignmentDate],
				[GoalAmount],
				[PayPeriodCostPre],
				[PayPeriodCostPost],
				[MonthlyCostPre],
				[MonthlyCostPost],
				[MonthlyPremium],
				[Volume],
				[EmployerKey],
				[eeApprovalFlagID],
				[ApprovedBy],
				[ApprovalDate],
				[RejectionReason],
				[ProofDocument],
				[ProofSubmissionDate],
				[ProofRequiredDate],
				[Rate],
				[RatePer],
				[PendingFlag],
				[SaveOrder],
				[TaxFlag],
				[BillingCode],
				[ReasonID],
				[ReasonText],
				[PriorCoverageMonth],
				[DataChangeDate],
				[AuditLogonID]
				)
				(
				SELECT  DISTINCT
						APC.[AppPersonRecordID],                                            -- [AppPersonRecordID]
						APC.[CampusPersonsCoverageID],                                      -- [PersonsCoverageID]
						APC.[CampusPersonsID],                                              -- [CampusPersonsID]
						APC.[ProductsID],                                                   -- [ProductsID]
						APC.[OptionsID],                                                    -- [OptionsID]
						APC.[EmployersID],                                                  -- [EmployersID]
						APC.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
						APC.[CoverageBeginDate],                                            -- [CoverageBeginDate]
						APC.[CoverageChangeDate],                                           -- [CoverageChangeDate]
						APC.[CoverageEndDate],                                              -- [CoverageEndDate]
						APC.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
						APC.[ProductStartDate],                                             -- [ProductStartDate]
						APC.[CarrierStartDate],                                             -- [CarrierStartDate]
						APC.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
						APC.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
						APC.[CoverageCostChangeDate],                                       -- [CoverageCostChangeDate]
						APC.[PseudoSSN],                                                    -- [PseudoSSN]
						APC.[eeElectionTypeID],                                             -- [eeElectionTypeID]
						APC.[eeEventID],                                                    -- [eeEventID]
						APC.[EventDate],                                                    -- [EventDate]
						APC.[PCPName1],                                                     -- [PCPName1]
						APC.[PCPName2],                                                     -- [PCPName2]
						APC.[EstPCP1Patient],                                               -- [EstPCP1Patient]
						APC.[EstPCP2Patient],                                               -- [EstPCP2Patient]
						APC.[AssignmentDate],                                               -- [AssignmentDate]
						APC.[GoalAmount],                                                   -- [GoalAmount]
						APC.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
						APC.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
						APC.[MonthlyCostPre],                                               -- [MonthlyCostPre]
						APC.[MonthlyCostPost],                                              -- [MonthlyCostPost]
						APC.[MonthlyPremium],                                               -- [MonthlyPremium]
						APC.[Volume],                                                       -- [Volume]
						APC.[EmployerKey],                                                  -- [EmployerKey]
						APC.[eeApprovalFlagID],                                             -- [eeApprovalFlagID]
						APC.[ApprovedBy],                                                   -- [ApprovedBy]
						APC.[ApprovalDate],                                                 -- [ApprovalDate]
						APC.[RejectionReason],                                              -- [RejectionReason]
						APC.[ProofDocument],                                                -- [ProofDocument]
						APC.[ProofSubmissionDate],                                          -- [ProofSubmissionDate]
						APC.[ProofRequiredDate],                                            -- [ProofRequiredDate]
						APC.[Rate],                                                         -- [Rate]
						APC.[RatePer],                                                      -- [RatePer]
						APC.[PendingFlag],                                                  -- [PendingFlag]
						1,                                                    				-- [SaveOrder]
						APC.[TaxFlag],                                                      -- [TaxFlag]
						APC.[BillingCode],                                                  -- [BillingCode]
						APC.[ReasonID],                                                     -- [ReasonID]
						APC.[ReasonText],                                                   -- [ReasonText]
						APC.[PriorCoverageMonth],                                           -- [PriorCoverageMonth]
						GETDATE(),                                               -- [DataChangeDate]
						APC.[AuditLogonID]                                                 -- [AuditLogonID]
				FROM 	AppPersonCoverage50 AS APC
						INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	APC.[mapJobsID]
													AND	P.[EmployersID]	=	APC.[EmployersID]
													AND	P.[PersonsID]	=	APC.[PersonsID]
													AND	P.[ChangeFlag]	=	'I'
				WHERE   APC.[mapJobsID] = @intJobsID
				AND		CAST(APC.[CoverageChangeDate] AS datetime) > GETDATE()
			)

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 40

				GOTO ERRORHANDLER
			END


		PRINT	'Inserted AppPersonCoverage'



		/************************************************************
				Insert Data in AppPersonCoverageHistory
		************************************************************/
		
		/************************************************************
				Get UpdateNumber value
		************************************************************/
		SELECT	@mUpdateNumber = dual
		FROM	dual


		PRINT	'Get UpdateNumber value'
		
		INSERT	INTO AppPersonCoverageHistory
				(
				[AppPersonRecordID],
				[PersonsCoverageID],
				[PersonsID],
				[ProductsID],
				[OptionsID],
				[EmployersID],
				[eeCoverageLevelsID],
				[CoverageBeginDate],
				[CoverageChangeDate],
				[CoverageEndDate],
				[TerminationAssignmentDate],
				[ProductStartDate],
				[CarrierStartDate],
				[CarrierTerminationDate],
				[ProdOptCovTerminationDate],
				[CoverageCostChangeDate],
				[PseudoSSN],
				[eeElectionTypeID],
				[eeEventID],
				[EventDate],
				[PCPName1],
				[PCPName2],
				[EstPCP1Patient],
				[EstPCP2Patient],
				[AssignmentDate],
				[GoalAmount],
				[PayPeriodCostPre],
				[PayPeriodCostPost],
				[MonthlyCostPre],
				[MonthlyCostPost],
				[MonthlyPremium],
				[Volume],
				[EmployerKey],
				[eeApprovalFlagID],
				[ApprovedBy],
				[ApprovalDate],
				[RejectionReason],
				[ProofDocument],
				[ProofSubmissionDate],
				[ProofRequiredDate],
				[Rate],
				[RatePer],
				[PendingFlag],
				[SaveOrder],
				[TaxFlag],
				[BillingCode],
				[ReasonID],
				[ReasonText],
				[PriorCoverageMonth],
				[DataChangeDate],
				[AuditLogonID],
				[UpdateNumber],
				[HistoryDataChangeDate]
				)
				(
				SELECT  DISTINCT
						APC.[AppPersonRecordID],                                            -- [AppPersonRecordID]
						APC.[PersonsCoverageID],                             	            -- [PersonsCoverageID]
						APC.[PersonsID],                                   	    	        -- [CampusPersonsID]
						APC.[ProductsID],                                                   -- [ProductsID]
						APC.[OptionsID],                                                    -- [OptionsID]
						APC.[EmployersID],                                                  -- [EmployersID]
						APC.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
						APC.[CoverageBeginDate],                                            -- [CoverageBeginDate]
						APC.[CoverageChangeDate],                                           -- [CoverageChangeDate]
						APC.[CoverageEndDate],                                              -- [CoverageEndDate]
						APC.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
						APC.[ProductStartDate],                                             -- [ProductStartDate]
						APC.[CarrierStartDate],                                             -- [CarrierStartDate]
						APC.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
						APC.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
						APC.[CoverageCostChangeDate],                                       -- [CoverageCostChangeDate]
						APC.[PseudoSSN],                                                    -- [PseudoSSN]
						APC.[eeElectionTypeID],                                             -- [eeElectionTypeID]
						APC.[eeEventID],                                                    -- [eeEventID]
						APC.[EventDate],                                                    -- [EventDate]
						APC.[PCPName1],                                                     -- [PCPName1]
						APC.[PCPName2],                                                     -- [PCPName2]
						APC.[EstPCP1Patient],                                               -- [EstPCP1Patient]
						APC.[EstPCP2Patient],                                               -- [EstPCP2Patient]
						APC.[AssignmentDate],                                               -- [AssignmentDate]
						APC.[GoalAmount],                                                   -- [GoalAmount]
						APC.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
						APC.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
						APC.[MonthlyCostPre],                                               -- [MonthlyCostPre]
						APC.[MonthlyCostPost],                                              -- [MonthlyCostPost]
						APC.[MonthlyPremium],                                               -- [MonthlyPremium]
						APC.[Volume],                                                       -- [Volume]
						APC.[EmployerKey],                                                  -- [EmployerKey]
						APC.[eeApprovalFlagID],                                             -- [eeApprovalFlagID]
						APC.[ApprovedBy],                                                   -- [ApprovedBy]
						APC.[ApprovalDate],                                                 -- [ApprovalDate]
						APC.[RejectionReason],                                              -- [RejectionReason]
						APC.[ProofDocument],                                                -- [ProofDocument]
						APC.[ProofSubmissionDate],                                          -- [ProofSubmissionDate]
						APC.[ProofRequiredDate],                                            -- [ProofRequiredDate]
						APC.[Rate],                                                         -- [Rate]
						APC.[RatePer],                                                      -- [RatePer]
						APC.[PendingFlag],                                                  -- [PendingFlag]
						APC.[SaveOrder],                                       				-- [SaveOrder]
						APC.[TaxFlag],                                                      -- [TaxFlag]
						APC.[BillingCode],                                                  -- [BillingCode]
						APC.[ReasonID],                                                     -- [ReasonID]
						APC.[ReasonText],                                                   -- [ReasonText]
						APC.[PriorCoverageMonth],                                           -- [PriorCoverageMonth]
						APC.[DataChangeDate],                                               -- [DataChangeDate]
						APC.[AuditLogonID],                                                 -- [AuditLogonID],
						@mUpdateNumber,
						GETDATE()
				FROM 	AppPersonCoverage AS APC
				WHERE   APC.[EmployersID] = @intEmployersID
				)
				
				
		
		
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 104

				GOTO ERRORHANDLER
			END
		
		
		PRINT	'Inserted AppPersonCoverageHistory'
		
		
		UPDATE	dual
		SET		dual	=	@mUpdateNumber + .0001



		/************************************************************
				Insert Data into  PersonCoverage
		************************************************************/
		INSERT	INTO PersonCoverage
				(
				[PersonsCoverageID],
				[PersonsID],
				[ProductsID],
				[OptionsID],
				[EmployersID],
				[eeCoverageLevelsID],
				[CoverageBeginDate],
				[CoverageChangeDate],
				[CoverageEndDate],
				[TerminationAssignmentDate],
				[ProductStartDate],
				[CarrierStartDate],
				[CarrierTerminationDate],
				[ProdOptCovTerminationDate],
				[CoverageCostChangeDate],
				[PseudoSSN],
				[eeElectionTypeID],
				[eeEventID],
				[EventDate],
				[PCPName1],
				[PCPName2],
				[EstPCP1Patient],
				[EstPCP2Patient],
				[AssignmentDate],
				[GoalAmount],
				[PayPeriodCostPre],
				[PayPeriodCostPost],
				[MonthlyCostPre],
				[MonthlyCostPost],
				[MonthlyPremium],
				[Volume],
				[EmployerKey],
				[Rate],
				[RatePer],
				[TaxFlag],
				[BillingCode],
				[ReasonID],
				[ReasonText],
				[PriorCoverageMonth],
				[DataChangeDate],
				[AuditLogonID],
				[Credits],
				[OriginalVolume],
				[VolumeAge],
				[PaidThroughDate],
				[ChangeComment]
				)
				(
				SELECT  DISTINCT
						APC.[CampusPersonsCoverageID],                                      -- [PersonsCoverageID]
						APC.[CampusPersonsID],                                              -- [CampusPersonsID]
						APC.[ProductsID],                                                   -- [ProductsID]
						APC.[OptionsID],                                                    -- [OptionsID]
						APC.[EmployersID],                                                  -- [EmployersID]
						APC.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
						APC.[CoverageBeginDate],                                            -- [CoverageBeginDate]
						APC.[CoverageChangeDate],                                           -- [CoverageChangeDate]
						APC.[CoverageEndDate],                                              -- [CoverageEndDate]
						APC.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
						APC.[ProductStartDate],                                             -- [ProductStartDate]
						APC.[CarrierStartDate],                                             -- [CarrierStartDate]
						APC.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
						APC.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
						APC.[CoverageCostChangeDate],                                       -- [CoverageCostChangeDate]
						APC.[PseudoSSN],                                                    -- [PseudoSSN]
						APC.[eeElectionTypeID],                                             -- [eeElectionTypeID]
						APC.[eeEventID],                                                    -- [eeEventID]
						APC.[EventDate],                                                    -- [EventDate]
						APC.[PCPName1],                                                     -- [PCPName1]
						APC.[PCPName2],                                                     -- [PCPName2]
						APC.[EstPCP1Patient],                                               -- [EstPCP1Patient]
						APC.[EstPCP2Patient],                                               -- [EstPCP2Patient]
						APC.[AssignmentDate],                                               -- [AssignmentDate]
						APC.[GoalAmount],                                                   -- [GoalAmount]
						APC.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
						APC.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
						APC.[MonthlyCostPre],                                               -- [MonthlyCostPre]
						APC.[MonthlyCostPost],                                              -- [MonthlyCostPost]
						APC.[MonthlyPremium],                                               -- [MonthlyPremium]
						APC.[Volume],                                                       -- [Volume]
						APC.[EmployerKey],                                                  -- [EmployerKey]
						APC.[Rate],                                                         -- [Rate]
						APC.[RatePer],                                                      -- [RatePer]
						APC.[TaxFlag],                                                      -- [TaxFlag]
						APC.[BillingCode],                                                  -- [BillingCode]
						APC.[ReasonID],                                                     -- [ReasonID]
						APC.[ReasonText],                                                   -- [ReasonText]
						APC.[PriorCoverageMonth],                                           -- [PriorCoverageMonth]
						GETDATE(),                                               			-- [DataChangeDate]
						APC.[AuditLogonID],                                                 -- [AuditLogonID]
						NULL,																-- [Credits]
						NULL,																-- [OriginalVolume]
						NULL,																-- [VolumeAge]
						NULL,																-- [PaidThroughDate]
						'Mapper Census Load'												-- [ChangeComment]				
				FROM 	AppPersonCoverage50 AS APC
						INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	APC.[mapJobsID]
													AND	P.[EmployersID]	=	APC.[EmployersID]
													AND	P.[PersonsID]	=	APC.[PersonsID]
													AND	P.[ChangeFlag]	=	'I'
				WHERE   APC.[mapJobsID] = @intJobsID
				AND		CAST(APC.[CoverageChangeDate] AS datetime) <= GETDATE()
				)


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 40

				GOTO ERRORHANDLER
			END


		PRINT	'Inserted PersonCoverage'

		/************************************************************
				Insert Data in PersonCoverageHistory
		************************************************************/
		
		/************************************************************
				Get UpdateNumber value
		************************************************************/
		SELECT	@mUpdateNumber = dual
		FROM	dual


		PRINT	'Get UpdateNumber value'
		
		
		/************************************************************
				Insert Data into  PersonCoverageHistory
		************************************************************/
		INSERT	INTO PersonCoverageHistory
				(
				[PersonsCoverageID],
				[PersonsID],
				[ProductsID],
				[OptionsID],
				[EmployersID],
				[eeCoverageLevelsID],
				[CoverageBeginDate],
				[CoverageChangeDate],
				[CoverageEndDate],
				[TerminationAssignmentDate],
				[ProductStartDate],
				[CarrierStartDate],
				[CarrierTerminationDate],
				[ProdOptCovTerminationDate],
				[CoverageCostChangeDate],
				[PseudoSSN],
				[eeElectionTypeID],
				[eeEventID],
				[EventDate],
				[PCPName1],
				[PCPName2],
				[EstPCP1Patient],
				[EstPCP2Patient],
				[AssignmentDate],
				[GoalAmount],
				[PayPeriodCostPre],
				[PayPeriodCostPost],
				[MonthlyCostPre],
				[MonthlyCostPost],
				[MonthlyPremium],
				[Volume],
				[EmployerKey],
				[Rate],
				[RatePer],
				[TaxFlag],
				[BillingCode],
				[ReasonID],
				[ReasonText],
				[PriorCoverageMonth],
				[DataChangeDate],
				[AuditLogonID],
				[Credits],
				[OriginalVolume],
				[VolumeAge],
				[PaidThroughDate],
				[ChangeComment],
				[UpdateNumber],
				[HistoryDataChangeDate]
				)
				(
				SELECT  DISTINCT
						PC.[PersonsCoverageID],                          	        	    -- [PersonsCoverageID]
						PC.[PersonsID],                                        	      	-- [PersonsID]
						PC.[ProductsID],                                    	            -- [ProductsID]
						PC.[OptionsID],                                                    -- [OptionsID]
						PC.[EmployersID],                                                  -- [EmployersID]
						PC.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
						PC.[CoverageBeginDate],                                            -- [CoverageBeginDate]
						PC.[CoverageChangeDate],                                           -- [CoverageChangeDate]
						PC.[CoverageEndDate],                                              -- [CoverageEndDate]
						PC.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
						PC.[ProductStartDate],                                             -- [ProductStartDate]
						PC.[CarrierStartDate],                                             -- [CarrierStartDate]
						PC.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
						PC.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
						PC.[CoverageCostChangeDate],                                       -- [CoverageCostChangeDate]
						PC.[PseudoSSN],                                                    -- [PseudoSSN]
						PC.[eeElectionTypeID],                                             -- [eeElectionTypeID]
						PC.[eeEventID],                                                    -- [eeEventID]
						PC.[EventDate],                                                    -- [EventDate]
						PC.[PCPName1],                                                     -- [PCPName1]
						PC.[PCPName2],                                                     -- [PCPName2]
						PC.[EstPCP1Patient],                                               -- [EstPCP1Patient]
						PC.[EstPCP2Patient],                                               -- [EstPCP2Patient]
						PC.[AssignmentDate],                                               -- [AssignmentDate]
						PC.[GoalAmount],                                                   -- [GoalAmount]
						PC.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
						PC.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
						PC.[MonthlyCostPre],                                               -- [MonthlyCostPre]
						PC.[MonthlyCostPost],                                              -- [MonthlyCostPost]
						PC.[MonthlyPremium],                                               -- [MonthlyPremium]
						PC.[Volume],                                                       -- [Volume]
						PC.[EmployerKey],                                                  -- [EmployerKey]
						PC.[Rate],                                                         -- [Rate]
						PC.[RatePer],                                                      -- [RatePer]
						PC.[TaxFlag],                                                      -- [TaxFlag]
						PC.[BillingCode],                                                  -- [BillingCode]
						PC.[ReasonID],                                                     -- [ReasonID]
						PC.[ReasonText],                                                   -- [ReasonText]
						PC.[PriorCoverageMonth],                                           -- [PriorCoverageMonth]
						PC.[DataChangeDate],                                      			-- [DataChangeDate]
						PC.[AuditLogonID],                                                 -- [AuditLogonID]
						PC.[Credits],														-- [Credits]
						PC.[OriginalVolume],												-- [OriginalVolume]
						PC.[VolumeAge],													-- [VolumeAge]
						PC.[PaidThroughDate],												-- [PaidThroughDate]
						PC.[ChangeComment],												-- [ChangeComment]	
						@mUpdateNumber,
						GETDATE()
				FROM 	PersonCoverage PC
				WHERE   PC.[EmployersID] = @intEmployersID
				)		






		/************************************************************
				Mark AppPersonCoverage50 record as inserted
		************************************************************/
		UPDATE	APC
		SET		[ChangeFlag] = 'I'
		FROM	AppPersonCoverage50 AS APC
				INNER JOIN AppPersonCoverage AS PC	ON 	PC.[EmployersID]		=	APC.[EmployersID]
													AND	PC.[PersonsID]			=	APC.[CampusPersonsID]
													AND	PC.[PersonsCoverageID]	=	APC.[CampusPersonsCoverageID]
		WHERE   APC.[mapJobsID] = @intJobsID
		AND		ISNULL(APC.[ChangeFlag], '') != 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 41

				GOTO ERRORHANDLER
			END


		PRINT	'Mark AppPersonCoverage50 record as inserted'


		/************************************************************
				Mark AppPersonCoverage50 record as inserted
		************************************************************/
		UPDATE	APC
		SET		[ChangeFlag] = 'I'
		FROM	AppPersonCoverage50 AS APC
				INNER JOIN PersonCoverage AS PC	ON 	PC.[EmployersID]		=	APC.[EmployersID]
												AND	PC.[PersonsID]			=	APC.[CampusPersonsID]
												AND	PC.[PersonsCoverageID]	=	APC.[CampusPersonsCoverageID]
		WHERE   APC.[mapJobsID] = @intJobsID
		AND		ISNULL(APC.[ChangeFlag], '') != 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 41

				GOTO ERRORHANDLER
			END


		PRINT	'Mark AppPersonCoverage50 record as inserted'


		/******************************************************************
				Enable all trigger on AppPersonCoverage
		*******************************************************************/
		IF(@intTriggerByPassOn = 0)
		BEGIN
			ALTER TABLE AppPersonCoverage
				ENABLE TRIGGER 
					ALL
		END			



		IF @@ERROR != 0 
			BEGIN
				SET @intError = 42

				GOTO ERRORHANDLER
			END


		PRINT	'Enable all trigger on AppPersonCoverage'


		/******************************************************************
				Enable all trigger on PersonCoverage
		*******************************************************************/
		IF(@intTriggerByPassOn = 0)
		BEGIN
			ALTER TABLE PersonCoverage
				ENABLE TRIGGER 
					ALL
		END			


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 42

				GOTO ERRORHANDLER
			END


		PRINT	'Enable all trigger on PersonCoverage'
	END
	

/******************************************************************
		Add MAX(DependentsID) to CampusDependentsID in Dependents50 for records 
		that are going to be inserted
*******************************************************************/
DECLARE	@iMaxDepID	int


SET		@Range = 
			(
				SELECT 	COUNT(*)
				FROM	Dependents50
				WHERE	[mapJobsID] = @intJobsID
				AND		ISNULL([ChangeFlag], '') = 'S'
			)


IF @Range > 0
	BEGIN
		EXEC dbo.stp_S_NewID	@FieldID 			= 	6,
								@Range 				= 	@Range,
								@PersonsID 			= 	0,
								@ProductsID 		= 	0,
								@EmployersID 		= 	0,
								@DependentsID 		= 	0,
								@PersonsCoverageID 	= 	0,
								@AuditLogonID 		= 	@AuditLogonID,
								@StartID 			= 	@StartID	OUTPUT,
								@EndID 				= 	@EndID		OUTPUT

		SET @iMaxDepID = @StartID - 1

		/*
		SELECT	@iMaxDepID = MAX([DependentsID])
		FROM	Dependents
		*/

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 43

				GOTO ERRORHANDLER
			END


		PRINT	'stp_S_NewID Get MAX(DependentsID)'


		/******************************************************************
				Set up CampusDependentsID in Dependents50 for records that are
				going to be inserted starting with 1.
		*******************************************************************/
		create table #tmp2
			  (
				[id_num] 		int 	IDENTITY(1, 1),
				[PersonsID]		int,
				[DependentsID]	int
			  )


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 97

				GOTO ERRORHANDLER
			END


		PRINT 'create table #tmp2'


		INSERT	INTO #tmp2
				(
					[PersonsID],
					[DependentsID]
				)
		SELECT	
				MP.[CampusPersonsID],
				MP.[DependentsID]
		FROM	Dependents50 AS MP
		WHERE	MP.[mapJobsID] = @intJobsID
		ORDER BY	
				MP.[CampusPersonsID],
				MP.[DependentsID]


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 98

				GOTO ERRORHANDLER
			END


		PRINT 'INSERT	INTO #tmp2'


		UPDATE 	MP
		SET		[CampusDependentsID]	=	t.[id_num] + @iMaxDepID
		FROM	Dependents50 AS MP
				INNER JOIN #tmp2 AS t	ON	t.[PersonsID]		=	MP.[CampusPersonsID]
										AND	t.[DependentsID]	=	MP.[DependentsID]
		WHERE	MP.[mapJobsID] = @intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 99

				GOTO ERRORHANDLER
			END


		PRINT 'UPDATE	Dependents50 CampusDependentsID'


		DROP TABLE #tmp2


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 44

				GOTO ERRORHANDLER
			END


		PRINT	'DROP TABLE #tmp2'


		/******************************************************************
				Disable all trigger on Dependents
		*******************************************************************/
		IF(@intTriggerByPassOn = 0)
		BEGIN
			ALTER TABLE Dependents 
				DISABLE TRIGGER 
					ALL
		END			



		IF @@ERROR != 0 
			BEGIN
				SET @intError = 45

				GOTO ERRORHANDLER
			END


		PRINT	'Disable all trigger on Dependents'


		/************************************************************
				Insert the Dependents50 Data into  Dependents
		************************************************************/
		INSERT	INTO Dependents
				(
				[DependentsID],
				[PersonsID],
				[EmployersID],
				-- [MapperID],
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
				[VerificationFlag],
				[VerificationChangeDate],
				[ExternalKey]
				)
				(
				SELECT DISTINCT
						D.[CampusDependentsID],                                           -- [CampusDependentsID]
						D.[CampusPersonsID],                                              -- [CampusPersonsID]
						D.[EmployersID],                                                  -- [EmployerID]
						-- D.[MapperID],                                                     -- [MapperID]
						D.[DependentOrder],                                               -- [DependentOrder]
						D.[IsBeneficiary],                                                -- [IsBeneficiary]
						D.[FirstName],                                                    -- [FirstName]
						D.[MiddleName],                                                   -- [MiddleName]
						D.[LastName],                                                     -- [LastName]
						D.[NameSuffix],                                                   -- [NameSuffix]
						D.[eeGenderID],                                                   -- [eeGenderID]
						D.[SSN],                                                          -- [SSN]
						D.[TaxID],                                                        -- [TaxID]
						D.[DateOfBirth],                                                  -- [DateOfBirth]
						D.[eeMaritalStatusID],                                            -- [eeMaritalStatusID]
						D.[Title],                                                        -- [Title]
						D.[Email],                                                        -- [Email]
						D.[SameAddressAsPerson],                                          -- [SameAddressAsD.rson]
						D.[Address],                                                      -- [Address]
						D.[Address2],                                                     -- [Address2]
						D.[City],                                                         -- [City]
						D.[State],                                                        -- [State]
						D.[Zip],                                                         -- [ZipCode.
						D.[County],                                                       -- [County]
						D.[Country],                                                      -- [Country]
						D.[HideUnhideFlag],                                               -- [HideUnhideFlag]
						D.[HomePhone],                                                    -- [HomePhone]
						D.[WorkPhone],                                                    -- [WorkPhone]
						D.[DeathDate],                                                    -- [DeathDate]
						D.[MedicareABeginDate],                                           -- [MedicareABeginDate]
						D.[MedicareAEndDate],                                             -- [MedicareAEndDate]
						D.[MedicareBBeginDate],                                           -- [MedicareBBeginDate]
						D.[MedicareBEndDate],                                             -- [MedicareBEndDate]
						D.[MedicareNumber],                                               -- [MedicareNumber]
						D.[MedicareReason],                                               -- [MedicareReason]
						D.[eeDependentRelationID],                                        -- [eeDependentRelationID]
						D.[eeDependentstatusID],                                          -- [eeDependentstatusID]
						D.[eeSalutationID],                                               -- [eeSalutationID]
						D.[EmployerKey],                                                  -- [EmployerKey]
						GETDATE(),                                               -- [DataChangeDate]
						D.[AuditLogonID],                                                 -- [AuditLogonID]
						ISNULL(D.[VerificationFlag],0),									 -- [VerificationFlag]
						ISNULL(D.[VerificationChangeDate],GETDATE()	),					 -- [VerificationChangeDate]
						D.[ExternalKey]													 -- [ExternalKey]
				FROM 	Dependents50 AS D 
						INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	D.[mapJobsID]
													AND	P.[EmployersID]	=	D.[EmployersID]
													AND	P.[PersonsID]	=	D.[PersonsID]
													AND	P.[ChangeFlag]	=	'I'
				WHERE	D.[mapJobsID] = @intJobsID
				AND		D.[CampusPersonsID] IS NOT NULL
				AND		ISNULL(D.[ChangeFlag], '') != 'I'
				)
				ORDER BY
						D.[CampusDependentsID]


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 46

				GOTO ERRORHANDLER
			END


		PRINT	'Insert the Dependents50 Data into  Dependents'


		/******************************************************************
				Enable all trigger on Dependents
		*******************************************************************/
		IF(@intTriggerByPassOn = 0)
		BEGIN
			ALTER TABLE Dependents 
				ENABLE TRIGGER 
					ALL
		END				



		IF @@ERROR != 0 
			BEGIN
				SET @intError = 47

				GOTO ERRORHANDLER
			END


		PRINT	'Enable all trigger on Dependents'


		/******************************************************************
				Update Dependents50.ChangeFlag to insert
		*******************************************************************/
		UPDATE	MP
		SET		[ChangeFlag] = 'I'
		FROM	Dependents50 AS MP
				INNER JOIN Dependents AS CP	ON	CP.[EmployersID]	=	MP.[EmployersID]
											AND	CP.[DependentsID]	=	ISNULL(MP.[CampusDependentsID], 0)
		WHERE	MP.[mapJobsID] = @intJobsID
		AND		ISNULL(MP.[ChangeFlag], '') != 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 48

				GOTO ERRORHANDLER
			END


		PRINT	'Updated Dependents50.ChangeFlag to insert'


		/************************************************************
				Get UpdateNumber value
		************************************************************/
		SELECT	@mUpdateNumber = dual
		FROM	dual

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 49

				GOTO ERRORHANDLER
			END


		PRINT	'Get UpdateNumber value'


		/************************************************************
				Insert the Dependents Data into  DependentsHistory
		************************************************************/
		INSERT	INTO DependentsHistory(
				[DependentsID],
				[PersonsID],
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
				[VerificationFlag],
				[VerificationChangeDate],
				[ExternalKey],
				[UpdateNumber],
				[HistoryDataChangeDate]
				)
				(
				SELECT DISTINCT
						P.[DependentsID],                                           	-- [DependentsID]
						P.[PersonsID],                                              	-- [PersonsID]
						P.[EmployersID],                                                  -- [EmployersID]
						P.[MapperID],                                                     -- [MapperID]
						P.[DependentOrder],                                               -- [DependentOrder]
						P.[IsBeneficiary],                                                -- [IsBeneficiary]
						P.[FirstName],                                                    -- [FirstName]
						P.[MiddleName],                                                   -- [MiddleName]
						P.[LastName],                                                     -- [LastName]
						P.[NameSuffix],                                                   -- [NameSuffix]
						P.[eeGenderID],                                                   -- [eeGenderID]
						P.[SSN],                                                          -- [SSN]
						P.[TaxID],                                                        -- [TaxID]
						P.[DateOfBirth],                                                  -- [DateOfBirth]
						P.[eeMaritalStatusID],                                            -- [eeMaritalStatusID]
						P.[Title],                                                        -- [Title]
						P.[Email],                                                        -- [Email]
						P.[SameAddressAsPerson],                                          -- [SameAddressAsPerson]
						P.[Address],                                                      -- [Address]
						P.[Address2],                                                     -- [Address2]
						P.[City],                                                         -- [City]
						P.[State],                                                        -- [State]
						P.[Zip],                                                          -- [Zip]
						P.[County],                                                       -- [County]
						P.[Country],                                                      -- [Country]
						P.[HideUnhideFlag],                                               -- [HideUnhideFlag]
						P.[HomePhone],                                                    -- [HomePhone]
						P.[WorkPhone],                                                    -- [WorkPhone]
						P.[DeathDate],                                                    -- [DeathDate]
						P.[MedicareABeginDate],                                           -- [MedicareABeginDate]
						P.[MedicareAEndDate],                                             -- [MedicareAEndDate]
						P.[MedicareBBeginDate],                                           -- [MedicareBBeginDate]
						P.[MedicareBEndDate],                                             -- [MedicareBEndDate]
						P.[MedicareNumber],                                               -- [MedicareNumber]
						P.[MedicareReason],                                               -- [MedicareReason]
						P.[eeDependentRelationID],                                        -- [eeDependentRelationID]
						P.[eeDependentstatusID],                                          -- [eeDependentstatusID]
						P.[eeSalutationID],                                               -- [eeSalutationID]
						P.[EmployerKey],                                                  -- [EmployerKey]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                -- [AuditLogonID]
						P.[VerificationFlag],											-- [VerificationFlag]
						P.[VerificationChangeDate],										-- [VerificationChangeDate]
						P.[ExternalKey],												-- [ExternalKey]
						@mUpdateNumber,													-- [UpdateNumber],
						GETDATE()														-- [HistoryDataChangeDate]
				FROM 	Dependents AS P 
				WHERE	P.[EmployersID] = @intEmployersID
				)
				ORDER BY	
						P.[DependentsID]


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 50

				GOTO ERRORHANDLER
			END


		PRINT	'Inserted data into DependentsHistory'


		UPDATE	dual
		SET		dual	=	@mUpdateNumber + .0001


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 51

				GOTO ERRORHANDLER
			END


		PRINT	'Update dual table'


		/************************************************************
				Update APPDEPENDENTCOVERAGE CampusDependentsID
		************************************************************/
		UPDATE	APC
		SET		[CampusDependentsID] = P.[CampusDependentsID]
		FROM	AppDependentCoverage50 AS APC
				INNER JOIN Dependents50 AS P	ON 	P.[mapJobsID]		=	APC.[mapJobsID]
												AND	P.[EmployersID]		=	APC.[EmployersID]
												AND	P.[DependentsID]	=	APC.[DependentsID]
												AND	ISNULL(P.[ChangeFlag], '')	=	'I'
		WHERE	APC.[mapJobsID]	=	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 52

				GOTO ERRORHANDLER
			END


		PRINT	'Update APPDEPENDENTCOVERAGE CampusDependentsID'


		/************************************************************
				Update BeneficiaryCoveragePercents50 CampusDependentsID
		************************************************************/
		UPDATE	APC
		SET		[CampusDependentsID] = P.[CampusDependentsID]
		FROM	BeneficiaryCoveragePercents50 AS APC
				INNER JOIN Dependents50 AS P	ON 	P.[mapJobsID]		=	APC.[mapJobsID]
												AND	P.[EmployersID]		=	APC.[EmployersID]
												AND	P.[DependentsID]	=	APC.[DependentsID]
												AND	ISNULL(P.[ChangeFlag], '')	=	'I'
		WHERE	APC.[mapJobsID]	=	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 53

				GOTO ERRORHANDLER
			END


		PRINT	'Update BeneficiaryCoveragePercents50 CampusDependentsID'


		/************************************************************
				Update DependentsAdditionalInfo50 CampusDependentsID
		************************************************************/
		UPDATE	APC
		SET		[CampusDependentsID] = P.[CampusDependentsID]
		FROM	DependentsAdditionalInfo50 AS APC
				INNER JOIN Dependents50 AS P	ON 	P.[mapJobsID]		=	APC.[mapJobsID]
												AND	P.[EmployersID]		=	APC.[EmployersID]
												AND	P.[DependentsID]	=	APC.[DependentsID]
												AND	ISNULL(P.[ChangeFlag], '')	=	'I'
		WHERE	APC.[mapJobsID]	=	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 54

				GOTO ERRORHANDLER
			END


		PRINT	'Update DependentsAdditionalInfo50 CampusDependentsID'


		/************************************************************
				Update DependentCOBCoverage50 CampusDependentsID
		************************************************************/
		UPDATE	APC
		SET		[CampusDependentsID] = P.[CampusDependentsID]
		FROM	DependentCOBCoverage50 AS APC
				INNER JOIN Dependents50 AS P	ON 	P.[mapJobsID]		=	APC.[mapJobsID]
												AND	P.[DependentsID]	=	APC.[DependentsID]
												AND	ISNULL(P.[ChangeFlag], '')	=	'I'
		WHERE	APC.[mapJobsID]	=	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 55

				GOTO ERRORHANDLER
			END


		PRINT	'Update DependentCOBCoverage50 CampusDependentsID'


		/************************************************************
				Insert the DependentsAdditionalInfo Data into Campus
		************************************************************/
		INSERT	INTO DependentsAdditionalInfo
				(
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
				(
				SELECT DISTINCT
						DAI.[CampusDependentsID],                                           -- [CampusDependentsID]
						DAI.[EmployersID],                                                  -- [EmployersID]
						DAI.[BirthState],                                                   -- [BirthState]
						DAI.[GrossAnnualPay],                                               -- [GrossAnnualPay]
						DAI.[HoursWorkedPerWeek],                                           -- [HoursWorkedPerWeek]
						DAI.[JobTitle],                                                     -- [JobTitle]
						DAI.[HireDate],                                                     -- [HireDate]
						DAI.[EmpName],                                                      -- [EmpName]
						DAI.[EmpAddress],                                                   -- [EmpAddress]
						DAI.[EmpAddress1],                                                  -- [EmpAddress1]
						DAI.[EmpCity],                                                      -- [EmpCity]
						DAI.[EmpState],                                                     -- [EmpState]
						DAI.[EmpZip],                                                       -- [EmpZip]
						DAI.[EmpPhone],                                                     -- [EmpPhone]
						DAI.[EmpFTID],                                                      -- [EmpFTID]
						DAI.[CurrentlyWorking],                                             -- [CurrentlyWorking]
						DAI.[OccupationCode],                                               -- [OccupationCode]
						DAI.[NamePrefix],                                                   -- [NamePrefix]
						DAI.[HealthRelatedCode],                                            -- [HealthRelatedCode]
						DAI.[Height],                                                       -- [Height]
						DAI.[Weight],                                                       -- [Weight]
						DAI.[SameMailingAddressFlag],                                       -- [SameMailingAddressFlag]
						DAI.[MailAddress],                                                  -- [MailAddress]
						DAI.[MailAddress1],                                                 -- [MailAddress1]
						DAI.[MailCity],                                                     -- [MailCity]
						DAI.[MailState],                                                    -- [MailState]
						DAI.[MailZip],                                                      -- [MailZip]
						DAI.[MailCounty],                                                   -- [MailCounty]
						DAI.[MailCountry],                                                  -- [MailCountry]
						DAI.[SchoolName],                                                   -- [SchoolName]
						DAI.[SchoolAddress],                                                -- [SchoolAddress]
						DAI.[SchoolAddress1],                                               -- [SchoolAddress1]
						DAI.[SchoolCity],                                                   -- [SchoolCity]
						DAI.[SchoolState],                                                  -- [SchoolState]
						DAI.[SchoolZip],                                                    -- [SchoolZip]
						DAI.[SchoolPhone],                                                  -- [SchoolPhone]
						DAI.[CustodialFlag],                                                -- [CustodialFlag]
						DAI.[ResponsiblePersonCode],                                        -- [ResponsiblePersonCode]
						DAI.[CustodialFirstName],                                           -- [CustodialFirstName]
						DAI.[CustodialLastName],                                            -- [CustodialLastName]
						DAI.[CustodialAddress],                                             -- [CustodialAddress]
						DAI.[CustodialAddress1],                                            -- [CustodialAddress1]
						DAI.[CustodialCity],                                                -- [CustodialCity]
						DAI.[CustodialState],                                               -- [CustodialState]
						DAI.[CustodialZip],                                                 -- [CustodialZip]
						DAI.[CustodialPhone],                                               -- [CustodialPhone]
						DAI.[EmployerKey],                                                  -- [EmployerKey]
						DAI.[DataChangeDate],                                               -- [DataChangeDate]
						DAI.[AuditLogonID]                                                 -- [AuditLogonID]
				FROM 	DependentsAdditionalInfo50 AS DAI 
						INNER JOIN Dependents50 AS D	ON	D.[mapJobsID]	=	DAI.[mapJobsID]
														AND	D.[EmployersID]	=	DAI.[EmployersID]
														AND	D.[ChangeFlag]	=	'I'
				WHERE	DAI.[mapJobsID] = @intJobsID
				AND		DAI.[CampusDependentsID] IS NOT NULL
				AND		ISNULL(DAI.[ChangeFlag], '') != 'I'
				)
				ORDER BY
						DAI.[CampusDependentsID]


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 56

				GOTO ERRORHANDLER
			END


		PRINT	'Inserted DependentsAdditionalInfo data'


		/******************************************************************
				Update DependentsAdditionalInfo50.ChangeFlag to insert
		*******************************************************************/
		UPDATE	MP
		SET		[ChangeFlag] = 'I'
		FROM	DependentsAdditionalInfo50 AS MP
				INNER JOIN DependentsAdditionalInfo AS CP	ON	CP.[EmployersID]	=	MP.[EmployersID]
															AND	CP.[DependentsID]	=	ISNULL(MP.[CampusDependentsID], 0)
		WHERE	MP.[mapJobsID] = @intJobsID
		AND		ISNULL(MP.[ChangeFlag], '') != 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 57

				GOTO ERRORHANDLER
			END


		PRINT	'Updated DependentsAdditionalInfo50.ChangeFlag to insert'
	END
	

/******************************************************************
		Set up AppDepRecordID,  CampusDependentCoverageID in 
		AppDependentCoverage50 for records that are going to be inserted 
		starting with 1.

EXEC stp_GetDependentCoverageID @DependentsID, @intPerCovID, @intDepCovId OUTPUT

Where 
@DependentsID = DependentsID
@intPerCovID = PersonsCoverageID

take the output and use that...


for the AppDepRecordID, use the max + 1 (like you have mentioned in your email)
*******************************************************************/
/******************************************************************
		Update ChangeFlag in AppDependentCoverage50 for records that have not
		already inserted into Campus
*******************************************************************/
UPDATE 	MP
SET		[ChangeFlag]	=	'S'
FROM	AppDependentCoverage50 AS MP
WHERE	MP.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 101

		GOTO ERRORHANDLER
	END


PRINT	'Update AppDependentCoverage50 ChangeFlag'


SET		@Range = 
			(
				SELECT 	COUNT(*)
				FROM	AppDependentCoverage50
				WHERE	[mapJobsID] = @intJobsID
				AND		ISNULL([ChangeFlag], '') = 'S'
			)


IF @Range > 0
	BEGIN
		create table #tmp4
			  (
				[id_num] 					int 	IDENTITY(1, 1),
				[CampusDependentsID]		int,
				[CampusPersonsCoverageID]	int
			  )


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 58

				GOTO ERRORHANDLER
			END


		PRINT	'create table #tmp4'

		INSERT	INTO #tmp4
				(
					[CampusDependentsID],
					[CampusPersonsCoverageID]
				)

		SELECT	APC.[CampusDependentsID],
				APC.[CampusPersonsCoverageID]
		FROM	AppDependentCoverage50 AS APC
		WHERE	APC.[mapJobsID] = @intJobsID
		ORDER BY
				[CampusDependentsID],
				[CampusPersonsCoverageID]


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 59

				GOTO ERRORHANDLER
			END


		PRINT	'INSERT	INTO #tmp4'

		DECLARE	@iMaxDCID		int
		DECLARE	@iMaxAppDepID	int
		DECLARE	@iDependentsID	int
		DECLARE	@iPerCovID		int


		EXEC dbo.stp_S_NewID	@FieldID 			= 	7,
								@Range 				= 	@Range,
								@PersonsID 			= 	0,
								@ProductsID 		= 	0,
								@EmployersID 		= 	0,
								@DependentsID 		= 	0,
								@PersonsCoverageID 	= 	0,
								@AuditLogonID 		= 	@AuditLogonID,
								@StartID 			= 	@StartID	OUTPUT,
								@EndID 				= 	@EndID		OUTPUT

		SET	@iMaxDCID = @StartID - 1


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 60

				GOTO ERRORHANDLER
			END


		PRINT	'stp_S_NewID	Get iMaxDCID'


		SET	@StartID 	= 0
		SET	@EndID 		= 0


		EXEC dbo.stp_S_NewID	@FieldID 			= 	8,
								@Range 				= 	@Range,
								@PersonsID 			= 	0,
								@ProductsID 		= 	0,
								@EmployersID 		= 	0,
								@DependentsID 		= 	0,
								@PersonsCoverageID 	= 	0,
								@AuditLogonID 		= 	@AuditLogonID,
								@StartID 			= 	@StartID	OUTPUT,
								@EndID 				= 	@EndID		OUTPUT

		SET	@iMaxAppDepID = @StartID - 1


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 61

				GOTO ERRORHANDLER
			END


		PRINT	'stp_S_NewID	Get iMaxAppDepID'


		/*
		SELECT 	@iMaxAppDepID = MAX(AppDepRecordID) + 1
		FROM 	AppDependentCoverage			


		SELECT	TOP 1
				@iDependentsID 	= 	ADC.[CampusDependentsID],
				@iPerCovID 		= 	ADC.[CampusPersonsCoverageID]
		FROM	AppDependentCoverage50 AS ADC
		WHERE	ADC.[mapJobsID] = @intJobsID
		AND		(
					ADC.[ChangeFlag] IS NULL OR
					ADC.[ChangeFlag] = 'S'
				)
		ORDER BY
				ADC.[CampusDependentsID],
				ADC.[CampusPersonsCoverageID]


		EXEC 	stp_GetDependentCoverageID @iDependentsID, @iPerCovID, @iMaxDCID OUTPUT


		PRINT	'stp_GetDependentCoverageID'
		*/


		UPDATE	APC
		SET		[AppDepRecordID] 				= 	t.[id_num] + @iMaxAppDepID,
				[CampusDependentCoveragesID] 	= 	t.[id_num] + @iMaxDCID,
				[ChangeFlag]					=	'S'
		FROM	AppDependentCoverage50 AS APC
				INNER JOIN #tmp4 AS t	ON	t.[CampusDependentsID]			=	APC.[CampusDependentsID]
										AND	t.[CampusPersonsCoverageID]		=	APC.[CampusPersonsCoverageID]
		WHERE	APC.[mapJobsID] = @intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 100

				GOTO ERRORHANDLER
			END


		PRINT	'Update AppDepRecordID & CampusDependentCoveragesID for AppDependentCoverage50.'


		DROP TABLE #tmp4


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 62

				GOTO ERRORHANDLER
			END


		PRINT	'DROP TABLE #tmp4'


		/******************************************************************
				Disable all trigger on AppDependentCoverage
		*******************************************************************/
		IF(@intTriggerByPassOn = 0)
		BEGIN
			ALTER TABLE AppDependentCoverage
				DISABLE TRIGGER 
					ALL
		END				
		


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 64

				GOTO ERRORHANDLER
			END


		PRINT	'Disable all trigger on AppDependentCoverage'
		
		
		/************************************************************
				Insert the AppDependentCoverage50 Data into  AppDependentCoverage
		************************************************************/
		INSERT	INTO AppDependentCoverage
				(
				[AppDepRecordID],
				[DependentCoveragesID],
				[DependentsID],
				[PersonsCoverageID],
				[EmployersID],
				[ProductStartDate],
				[CoverageBeginDate],
				[CoverageChangeDate],
				[CoverageEndDate],
				[TerminationAssignmentDate],
				[PseudoSSN],
				[eeElectionTypeID],
				[eeEventID],
				[EventDate],
				[PCPName1],
				[PCPName2],
				[EstPCP1Patient],
				[EstPCP2Patient],
				[AssignmentDate],
				[OverageCoverageFlag],
				[EmployerKey],
				[eeApprovalFlagID],
				[ApprovedBy],
				[ApprovalDate],
				[RejectionReason],
				[ProofDocument],
				[ProofSubmissionDate],
				[SaveOrder],
				[PriorCoverageMonth],
				[ReasonID],
				[ReasonText],
				[AppPersonRecordID],
				[DataChangeDate],
				[AuditLogonID],
				[ProductsID],
				[OptionsID],
				[eeCoverageLevelsID],
				[CarrierStartDate],
				[CarrierTerminationDate],
				[ProdOptCovTerminationDate]
				)
				(
				SELECT 	DISTINCT
						ADC.[AppDepRecordID],                                               -- [AppDepRecordID]
						ADC.[CampusDependentCoveragesID],                                   -- [CampusDependentCoveragesID]
						ADC.[CampusDependentsID],                                           -- [CampusDependentsID]
						ADC.[CampusPersonsCoverageID],                                      -- [CampusPersonsCoverageID]
						ADC.[EmployersID],                                                  -- [EmployersID]
						ADC.[ProductStartDate],                                             -- [ProductStartDate]
						ADC.[CoverageBeginDate],                                            -- [CoverageBeginDate]
						ADC.[CoverageChangeDate],                                           -- [CoverageChangeDate]
						ADC.[CoverageEndDate],                                              -- [CoverageEndDate]
						ADC.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
						ADC.[PseudoSSN],                                                    -- [PseudoSSN]
						ADC.[eeElectionTypeID],                                             -- [eeElectionTypeID]
						ADC.[eeEventID],                                                    -- [eeEventID]
						ADC.[EventDate],                                                    -- [EventDate]
						ADC.[PCPName1],                                                     -- [PCPName1]
						ADC.[PCPName2],                                                     -- [PCPName2]
						ADC.[EstPCP1Patient],                                               -- [EstPCP1Patient]
						ADC.[EstPCP2Patient],                                               -- [EstPCP2Patient]
						ADC.[AssignmentDate],                                               -- [AssignmentDate]
						ADC.[OverageCoverageFlag],                                          -- [OverageCoverageFlag]
						ADC.[EmployerKey],                                                  -- [EmployerKey]
						ADC.[eeApprovalFlagID],                                             -- [eeApprovalFlagID]
						ADC.[ApprovedBy],                                                   -- [ApprovedBy]
						ADC.[ApprovalDate],                                                 -- [ApprovalDate]
						ADC.[RejectionReason],                                              -- [RejectionReason]
						ADC.[ProofDocument],                                                -- [ProofDocument]
						ADC.[ProofSubmissionDate],                                          -- [ProofSubmissionDate]
						1,                                                    				-- [SaveOrder]
						ADC.[PriorCoverageMonth],                                           -- [PriorCoverageMonth]
						ADC.[ReasonID],                                                     -- [ReasonID]
						ADC.[ReasonText],                                                   -- [ReasonText]
						ADC.[AppPersonRecordID],                                            -- [AppPersonRecordID]
						GETDATE(),                                               		-- [DataChangeDate]
						ADC.[AuditLogonID],                                                 -- [AuditLogonID]
						APC.[ProductsID],
						APC.[OptionsID],
						APC.[eeCoverageLevelsID],
						APC.[CarrierStartDate],
						APC.[CarrierTerminationDate],
						APC.[ProdOptCovTerminationDate]

				FROM 	AppDependentCoverage50 AS ADC 
						INNER JOIN Dependents50 AS D	ON	D.[mapJobsID]		=	ADC.[mapJobsID]
														AND	D.[EmployersID]		=	ADC.[EmployersID]
														AND	D.[DependentsID]	=	ADC.[DependentsID]
														AND	D.[ChangeFlag]		=	'I'
						INNER JOIN Persons50 AS P		ON	P.[mapJobsID]		=	D.[mapJobsID]
														AND	P.[EmployersID]		=	D.[EmployersID]
														AND	P.[PersonsID]		=	D.[PersonsID]
														AND	P.[ChangeFlag]		=	'I'
						INNER JOIN AppPersonCoverage50 APC
														ON APC.[mapJobsID]		=	ADC.[mapJobsID]
														AND APC.[EmployersID]	=	ADC.[EmployersID]
														AND APC.[CampusPersonsCoverageID] = ADC.[CampusPersonsCoverageID]
						
				WHERE	ADC.[mapJobsID] = @intJobsID
				AND		ADC.[CampusDependentsID] IS NOT NULL
				AND		ADC.[CampusPersonsCoverageID] IS NOT NULL
				AND		ISNULL(ADC.[ChangeFlag], '') != 'I'
				AND		CAST(ADC.[CoverageChangeDate] AS datetime) > GETDATE()

				)
				ORDER BY
						ADC.[CampusDependentsID]


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 65

				GOTO ERRORHANDLER
			END


		PRINT 'Insert the AppDependentCoverage50 Data into  AppDependentCoverage'
		
		/************************************************************
				Get UpdateNumber value
		************************************************************/
		SELECT	@mUpdateNumber = dual
		FROM	dual


		PRINT	'Get UpdateNumber value for AppDependentCoverageHistory'
		
		/************************************************************
				Insert Data in AppDependentCoverageHistory
		************************************************************/
		INSERT	INTO AppDependentCoverageHistory
		(
				[AppDepRecordID],
				[DependentCoveragesID],
				[DependentsID],
				[PersonsCoverageID],
				[EmployersID],
				[ProductStartDate],
				[CoverageBeginDate],
				[CoverageChangeDate],
				[CoverageEndDate],
				[TerminationAssignmentDate],
				[PseudoSSN],
				[eeElectionTypeID],
				[eeEventID],
				[EventDate],
				[PCPName1],
				[PCPName2],
				[EstPCP1Patient],
				[EstPCP2Patient],
				[AssignmentDate],
				[OverageCoverageFlag],
				[EmployerKey],
				[eeApprovalFlagID],
				[ApprovedBy],
				[ApprovalDate],
				[RejectionReason],
				[ProofDocument],
				[ProofSubmissionDate],
				[SaveOrder],
				[PriorCoverageMonth],
				[ReasonID],
				[ReasonText],
				[AppPersonRecordID],
				[DataChangeDate],
				[AuditLogonID],
				[ProductsID],
				[OptionsID],
				[eeCoverageLevelsID],
				[CarrierStartDate],
				[CarrierTerminationDate],
				[ProdOptCovTerminationDate],
				[UpdateNumber],
				[HistoryDataChangeDate]
			)
			(
			SELECT 	DISTINCT
					ADC.[AppDepRecordID],                                               -- [AppDepRecordID]
					ADC.[DependentCoveragesID],                                   -- [DependentCoveragesID]
					ADC.[DependentsID],                                           -- [DependentsID]
					ADC.[PersonsCoverageID],                                      -- [PersonsCoverageID]
					ADC.[EmployersID],                                                  -- [EmployersID]
					ADC.[ProductStartDate],                                             -- [ProductStartDate]
					ADC.[CoverageBeginDate],                                            -- [CoverageBeginDate]
					ADC.[CoverageChangeDate],                                           -- [CoverageChangeDate]
					ADC.[CoverageEndDate],                                              -- [CoverageEndDate]
					ADC.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
					ADC.[PseudoSSN],                                                    -- [PseudoSSN]
					ADC.[eeElectionTypeID],                                             -- [eeElectionTypeID]
					ADC.[eeEventID],                                                    -- [eeEventID]
					ADC.[EventDate],                                                    -- [EventDate]
					ADC.[PCPName1],                                                     -- [PCPName1]
					ADC.[PCPName2],                                                     -- [PCPName2]
					ADC.[EstPCP1Patient],                                               -- [EstPCP1Patient]
					ADC.[EstPCP2Patient],                                               -- [EstPCP2Patient]
					ADC.[AssignmentDate],                                               -- [AssignmentDate]
					ADC.[OverageCoverageFlag],                                          -- [OverageCoverageFlag]
					ADC.[EmployerKey],                                                  -- [EmployerKey]
					ADC.[eeApprovalFlagID],                                             -- [eeApprovalFlagID]
					ADC.[ApprovedBy],                                                   -- [ApprovedBy]
					ADC.[ApprovalDate],                                                 -- [ApprovalDate]
					ADC.[RejectionReason],                                              -- [RejectionReason]
					ADC.[ProofDocument],                                                -- [ProofDocument]
					ADC.[ProofSubmissionDate],                                          -- [ProofSubmissionDate]
					ADC.[SaveOrder],                                           			-- [SaveOrder]
					ADC.[PriorCoverageMonth],                                           -- [PriorCoverageMonth]
					ADC.[ReasonID],                                                     -- [ReasonID]
					ADC.[ReasonText],                                                   -- [ReasonText]
					ADC.[AppPersonRecordID],                                            -- [AppPersonRecordID]
					ADC.[DataChangeDate],				                          		-- [DataChangeDate]
					ADC.[AuditLogonID],                                                 -- [AuditLogonID]
					ADC.[ProductsID],
					ADC.[OptionsID],
					ADC.[eeCoverageLevelsID],
					ADC.[CarrierStartDate],
					ADC.[CarrierTerminationDate],
					ADC.[ProdOptCovTerminationDate],
					@mUpdateNumber,
					GETDATE()
			FROM 	AppDependentCoverage AS ADC 
			WHERE	ADC.[EmployersID] = @intEmployersID
			)
	

		/******************************************************************
				Enable all trigger on AppDependentCoverage
		*******************************************************************/
		IF(@intTriggerByPassOn = 0)
		BEGIN
			ALTER TABLE AppDependentCoverage
				ENABLE TRIGGER 
					ALL		
		END			

		
		/******************************************************************
				Disable all trigger on DependentCoverage
		*******************************************************************/
		IF(@intTriggerByPassOn = 0)
		BEGIN
			ALTER TABLE DependentCoverage
				DISABLE TRIGGER 
					ALL
		END				

		
		
		/************************************************************
				Insert the AppDependentCoverage50 Data into  DependentCoverage
		************************************************************/
		INSERT	INTO DependentCoverage
			(
				[DependentCoveragesID],
				[DependentsID],
				[PersonsCoverageID],
				[EmployersID],
				[ProductStartDate],
				[CoverageBeginDate],
				[CoverageChangeDate],
				[CoverageEndDate],
				[TerminationAssignmentDate],
				[PseudoSSN],
				[eeElectionTypeID],
				[eeEventID],
				[EventDate],
				[PCPName1],
				[PCPName2],
				[EstPCP1Patient],
				[EstPCP2Patient],
				[AssignmentDate],
				[OverageCoverageFlag],
				[PriorCoverageMonth],
				[ReasonID],
				[ReasonText],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[ProductsID],
				[OptionsID],
				[eeCoverageLevelsID],
				[CarrierStartDate],
				[CarrierTerminationDate],
				[ProdOptCovTerminationDate]
			)
			(
			SELECT 	DISTINCT
				ADC.[CampusDependentCoveragesID],                                   -- [CampusDependentCoveragesID]
				ADC.[CampusDependentsID],                                           -- [CampusDependentsID]
				ADC.[CampusPersonsCoverageID],                                      -- [CampusPersonsCoverageID]
				ADC.[EmployersID],                                                  -- [EmployersID]
				ADC.[ProductStartDate],                                             -- [ProductStartDate]
				ADC.[CoverageBeginDate],                                            -- [CoverageBeginDate]
				ADC.[CoverageChangeDate],                                           -- [CoverageChangeDate]
				ADC.[CoverageEndDate],                                              -- [CoverageEndDate]
				ADC.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
				ADC.[PseudoSSN],                                                    -- [PseudoSSN]
				ADC.[eeElectionTypeID],                                             -- [eeElectionTypeID]
				ADC.[eeEventID],                                                    -- [eeEventID]
				ADC.[EventDate],                                                    -- [EventDate]
				ADC.[PCPName1],                                                     -- [PCPName1]
				ADC.[PCPName2],                                                     -- [PCPName2]
				ADC.[EstPCP1Patient],                                               -- [EstPCP1Patient]
				ADC.[EstPCP2Patient],                                               -- [EstPCP2Patient]
				ADC.[AssignmentDate],                                               -- [AssignmentDate]
				ADC.[OverageCoverageFlag],                                          -- [OverageCoverageFlag]
				ADC.[PriorCoverageMonth],                                           -- [PriorCoverageMonth]
				ADC.[ReasonID],                                                     -- [ReasonID]				
				ADC.[ReasonText],                                                   -- [ReasonText]									
				ADC.[EmployerKey],                                                  -- [EmployerKey]
				GETDATE(),                                               		-- [DataChangeDate]
				ADC.[AuditLogonID],                                                 -- [AuditLogonID]
				APC.[ProductsID],
				APC.[OptionsID],
				APC.[eeCoverageLevelsID],
				APC.[CarrierStartDate],
				APC.[CarrierTerminationDate],
				APC.[ProdOptCovTerminationDate]
			FROM 	AppDependentCoverage50 AS ADC 
					INNER JOIN Dependents50 AS D	ON	D.[mapJobsID]		=	ADC.[mapJobsID]
													AND	D.[EmployersID]		=	ADC.[EmployersID]
													AND	D.[DependentsID]	=	ADC.[DependentsID]
													AND	D.[ChangeFlag]		=	'I'
					INNER JOIN Persons50 AS P		ON	P.[mapJobsID]		=	D.[mapJobsID]
													AND	P.[EmployersID]		=	D.[EmployersID]
													AND	P.[PersonsID]		=	D.[PersonsID]
													AND	P.[ChangeFlag]		=	'I'
					INNER JOIN AppPersonCoverage50 APC
													ON APC.[mapJobsID]		=	ADC.[mapJobsID]
													AND APC.[EmployersID]	=	ADC.[EmployersID]
													AND APC.[CampusPersonsCoverageID] = ADC.[CampusPersonsCoverageID]
													
			WHERE	ADC.[mapJobsID] = @intJobsID
			AND		ADC.[CampusDependentsID] IS NOT NULL
			AND		ADC.[CampusPersonsCoverageID] IS NOT NULL
			AND		CAST(ADC.[CoverageChangeDate] AS datetime) <= GETDATE()
		)
		
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 103

				GOTO ERRORHANDLER
			END	
		
		
		PRINT	'Inserted DependentCoverage'
		
		/************************************************************
				Get UpdateNumber value
		************************************************************/

		SELECT	@mUpdateNumber = dual
		FROM	dual


		PRINT	'Get UpdateNumber value for DependentCoverageHistory'

		/************************************************************
				Insert Data in DependentCoverageHistory
		************************************************************/
		
		INSERT	INTO DependentCoverageHistory	
		(
			[DependentCoveragesID],
			[DependentsID],
			[PersonsCoverageID],
			[EmployersID],
			[ProductStartDate],
			[CoverageBeginDate],
			[CoverageChangeDate],
			[CoverageEndDate],
			[TerminationAssignmentDate],
			[PseudoSSN],
			[eeElectionTypeID],
			[eeEventID],
			[EventDate],
			[PCPName1],
			[PCPName2],
			[EstPCP1Patient],
			[EstPCP2Patient],
			[AssignmentDate],
			[OverageCoverageFlag],
			[PriorCoverageMonth],
			[ReasonID],
			[ReasonText],
			[EmployerKey],
			[DataChangeDate],
			[AuditLogonID],
			[ProductsID],
			[OptionsID],
			[eeCoverageLevelsID],
			[CarrierStartDate],
			[CarrierTerminationDate],
			[ProdOptCovTerminationDate],
			[UpdateNumber],
			[HistoryDataChangeDate]
		)
		(
		SELECT 	DISTINCT
			DC.[DependentCoveragesID],                                   		-- [DependentCoveragesID]
			DC.[DependentsID],                                         		   -- [DependentsID]
			DC.[PersonsCoverageID],                                     	   -- [PersonsCoverageID]
			DC.[EmployersID],                                                  -- [EmployersID]
			DC.[ProductStartDate],                                             -- [ProductStartDate]
			DC.[CoverageBeginDate],                                            -- [CoverageBeginDate]
			DC.[CoverageChangeDate],                                           -- [CoverageChangeDate]
			DC.[CoverageEndDate],                                              -- [CoverageEndDate]
			DC.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
			DC.[PseudoSSN],                                                    -- [PseudoSSN]
			DC.[eeElectionTypeID],                                             -- [eeElectionTypeID]
			DC.[eeEventID],                                                    -- [eeEventID]
			DC.[EventDate],                                                    -- [EventDate]
			DC.[PCPName1],                                                     -- [PCPName1]
			DC.[PCPName2],                                                     -- [PCPName2]
			DC.[EstPCP1Patient],                                               -- [EstPCP1Patient]
			DC.[EstPCP2Patient],                                               -- [EstPCP2Patient]
			DC.[AssignmentDate],                                               -- [AssignmentDate]
			DC.[OverageCoverageFlag],                                          -- [OverageCoverageFlag]
			DC.[PriorCoverageMonth],                                           -- [PriorCoverageMonth]
			DC.[ReasonID],                                                     -- [ReasonID]				
			DC.[ReasonText],                                                   -- [ReasonText]									
			DC.[EmployerKey],                                                  -- [EmployerKey]
			DC.[DataChangeDate],                                               		-- [DataChangeDate]
			DC.[AuditLogonID],                                                 -- [AuditLogonID]
			DC.[ProductsID],
			DC.[OptionsID],
			DC.[eeCoverageLevelsID],
			DC.[CarrierStartDate],
			DC.[CarrierTerminationDate],
			DC.[ProdOptCovTerminationDate],
			@mUpdateNumber,
			GETDATE()
			
		FROM 	DependentCoverage AS DC 
		WHERE	DC.[EmployersID] = @intEmployersID
		)
		
		
		/******************************************************************
				Update AppDependentCoverage50.ChangeFlag to insert
		*******************************************************************/
		UPDATE	MP
		SET		[ChangeFlag] = 'I'
		FROM	AppDependentCoverage50 AS MP
				INNER JOIN AppDependentCoverage AS CP	ON	CP.[EmployersID]			=	MP.[EmployersID]
														AND	CP.[DependentsID]			=	ISNULL(MP.[CampusDependentsID], 0)
														AND	CP.[DependentCoveragesID]	=	ISNULL(MP.[CampusDependentCoveragesID], 0)
														AND	CP.[PersonsCoverageID]		=	ISNULL(MP.[CampusPersonsCoverageID], 0)
		WHERE	MP.[mapJobsID] = @intJobsID
		AND		ISNULL(MP.[ChangeFlag], '') != 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 66

				GOTO ERRORHANDLER
			END


		PRINT	'Updated AppDependentCoverage50.ChangeFlag to insert'


		/******************************************************************
				Update AppDependentCoverage50.ChangeFlag to insert
		*******************************************************************/
		UPDATE	MP
		SET		[ChangeFlag] = 'I'
		FROM	AppDependentCoverage50 AS MP
				INNER JOIN DependentCoverage AS CP	ON	CP.[EmployersID]			=	MP.[EmployersID]
													AND	CP.[DependentsID]			=	ISNULL(MP.[CampusDependentsID], 0)
													AND	CP.[DependentCoveragesID]	=	ISNULL(MP.[CampusDependentCoveragesID], 0)
													AND	CP.[PersonsCoverageID]		=	ISNULL(MP.[CampusPersonsCoverageID], 0)
		WHERE	MP.[mapJobsID] = @intJobsID
		AND		ISNULL(MP.[ChangeFlag], '') != 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 66

				GOTO ERRORHANDLER
			END


		PRINT	'Updated AppDependentCoverage50.ChangeFlag to insert'


		/******************************************************************
				Enable all trigger on AppDependentCoverage
		*******************************************************************/
		IF(@intTriggerByPassOn = 0)
		BEGIN
			ALTER TABLE DependentCoverage
				ENABLE TRIGGER 
					ALL
		END			



		IF @@ERROR != 0 
			BEGIN
				SET @intError = 67

				GOTO ERRORHANDLER
			END


		PRINT	'Enable all trigger on AppDependentCoverage'
	END
	

/************************************************************
		Insert Data into  -- BeneficiaryCoveragePercents --
************************************************************/
INSERT	INTO BeneficiaryCoveragePercents(
		[PersonsID],
		[DependentsID],
		[ProductsID],
		[EmployersID],
		[IsPrimary],
		[Percentage],
		[AssignmentDate],
		[EmployerKey],
		[DataChangeDate],
		[AuditLogonID]
		)
		(
		SELECT 	DISTINCT
				BPC.[CampusPersonsID],                                              -- [CampusPersonsID]
				BPC.[CampusDependentsID],                                           -- [CampusDependentsID]
				BPC.[ProductsID],                                           		-- [ProductsID]
				BPC.[EmployersID],                                                  -- [EmployersID]
				BPC.[IsPrimary],                                                    -- [IsPrimary]
				BPC.[Percentage],                                                   -- [Percentage]
				BPC.[AssignmentDate],                                               -- [AssignmentDate]
				BPC.[EmployerKey],                                                  -- [EmployerKey]
				GETDATE(),                                               			-- [DataChangeDate]
				BPC.[AuditLogonID]                                                 -- [AuditLogonID]
		FROM 	BeneficiaryCoveragePercents50 AS BPC 
				INNER JOIN Dependents50 AS D	ON	D.[mapJobsID]		=	BPC.[mapJobsID]
												AND	D.[EmployersID]		=	BPC.[EmployersID]
												AND	D.[DependentsID]	=	BPC.[DependentsID]
												AND	D.[ChangeFlag]		=	'I'
				INNER JOIN Persons50 AS P		ON	P.[mapJobsID]		=	BPC.[mapJobsID]
												AND	P.[EmployersID]		=	BPC.[EmployersID]
												AND	P.[PersonsID]		=	BPC.[PersonsID]
												AND	P.[ChangeFlag]		=	'I'
		WHERE	BPC.[mapJobsID] = @intJobsID
		AND		BPC.[CampusPersonsID] IS NOT NULL
		AND		BPC.[CampusDependentsID] IS NOT NULL
		AND		ISNULL(BPC.[ChangeFlag], '') != 'I'
		)
		ORDER BY
				BPC.[CampusPersonsID],
				BPC.[CampusDependentsID]

/************************************************************
		Insert Data into  -- BeneficiaryCoveragePercentsHistory --
************************************************************/
		SELECT	@mUpdateNumber = dual
		FROM	dual

		INSERT	INTO BeneficiaryCoveragePercentsHistory (
				[PersonsID],
				[DependentsID],
				[ProductsID],
				[EmployersID],
				[IsPrimary],
				[Percentage],
				[AssignmentDate],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[UpdateNumber],
				[HistoryDataChangeDate]
				)
				(
				SELECT 	DISTINCT
						BPC.[CampusPersonsID],                                              -- [CampusPersonsID]
						BPC.[CampusDependentsID],                                           -- [CampusDependentsID]
						BPC.[ProductsID],                                           		-- [ProductsID]
						BPC.[EmployersID],                                                  -- [EmployersID]
						BPC.[IsPrimary],                                                    -- [IsPrimary]
						BPC.[Percentage],                                                   -- [Percentage]
						BPC.[AssignmentDate],                                               -- [AssignmentDate]
						BPC.[EmployerKey],                                                  -- [EmployerKey]
						GETDATE(),                                               			-- [DataChangeDate]
						BPC.[AuditLogonID],                                                 -- [AuditLogonID]
						@mUpdateNumber,														-- [UpdateNumber]
						getdate()															-- [HistoryDataChangeDate]
				FROM 	BeneficiaryCoveragePercents50 AS BPC 
						INNER JOIN Dependents50 AS D	ON	D.[mapJobsID]		=	BPC.[mapJobsID]
														AND	D.[EmployersID]		=	BPC.[EmployersID]
														AND	D.[DependentsID]	=	BPC.[DependentsID]
														AND	D.[ChangeFlag]		=	'I'
						INNER JOIN Persons50 AS P		ON	P.[mapJobsID]		=	BPC.[mapJobsID]
														AND	P.[EmployersID]		=	BPC.[EmployersID]
														AND	P.[PersonsID]		=	BPC.[PersonsID]
														AND	P.[ChangeFlag]		=	'I'
				WHERE	BPC.[mapJobsID] = @intJobsID
				AND		BPC.[CampusPersonsID] IS NOT NULL
				AND		BPC.[CampusDependentsID] IS NOT NULL
				AND		ISNULL(BPC.[ChangeFlag], '') != 'I'
				)
				ORDER BY
						BPC.[CampusPersonsID],
						BPC.[CampusDependentsID]

IF @@ERROR != 0 
	BEGIN
		SET @intError = 68

		GOTO ERRORHANDLER
	END


PRINT	'INSERTED data for BeneficiaryCoveragePercents.'


/******************************************************************
		Update BeneficiaryCoveragePercents50.ChangeFlag to insert
*******************************************************************/
UPDATE	MP
SET		[ChangeFlag] = 'I'
FROM	BeneficiaryCoveragePercents50 AS MP
		INNER JOIN BeneficiaryCoveragePercents AS CP	ON	CP.[EmployersID]	=	MP.[EmployersID]
														AND	CP.[DependentsID]	=	ISNULL(MP.[CampusDependentsID], 0)
														AND	CP.[PersonsID]		=	ISNULL(MP.[CampusPersonsID], 0)
														AND	CP.[ProductsID]		=	ISNULL(MP.[ProductsID], 0)
WHERE	MP.[mapJobsID] = @intJobsID
AND		ISNULL(MP.[ChangeFlag], '') != 'I'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 69

		GOTO ERRORHANDLER
	END


PRINT	'Updated BeneficiaryCoveragePercents50.ChangeFlag to insert'


/************************************************************
		Insert the Data into  -- NextYearSalaries --
************************************************************/
INSERT	INTO NextYearSalaries
		(
		[PersonsID],
		[PayCycleID],
		[EmployersID],
		[Salary1Value],
		[Salary2Value],
		[Salary3Value],
		[Salary4Value],
		[Salary5Value],
		[Salary6Value],
		[Salary7Value],
		[EmployerKey],
		[DataChangeDate],
		[AuditLogonID]
		)
		(
		SELECT 	DISTINCT
				NYS.[CampusPersonsID],                                              -- [CampusPersonsID]
				NYS.[PayCycleID],                                                   -- [PayCycleID]
				NYS.[EmployersID],                                                  -- [EmployersID]
				NYS.[Salary1Value],                                                 -- [Salary1Value]
				NYS.[Salary2Value],                                                 -- [Salary2Value]
				NYS.[Salary3Value],                                                 -- [Salary3Value]
				NYS.[Salary4Value],                                                 -- [Salary4Value]
				NYS.[Salary5Value],                                                 -- [Salary5Value]
				NYS.[Salary6Value],                                                 -- [Salary6Value]
				NYS.[Salary7Value],                                                 -- [Salary7Value]
				NYS.[EmployerKey],                                                  -- [EmployerKey]
				GETDATE(),                                               		-- [DataChangeDate]
				NYS.[AuditLogonID]                                                 -- [AuditLogonID]
		FROM 	NextYearSalaries50 AS NYS 
				INNER JOIN Persons50 AS P		ON	P.[mapJobsID]		=	NYS.[mapJobsID]
												AND	P.[EmployersID]		=	NYS.[EmployersID]
												AND	P.[PersonsID]		=	NYS.[PersonsID]
												AND	P.[ChangeFlag]		=	'I'
		WHERE	NYS.[mapJobsID] = @intJobsID
		AND		NYS.[CampusPersonsID] IS NOT NULL
		AND		ISNULL(NYS.[ChangeFlag], '') != 'I'
		)
		ORDER BY
				NYS.[CampusPersonsID]


IF @@ERROR != 0 
	BEGIN
		SET @intError = 70

		GOTO ERRORHANDLER
	END


PRINT	'INSERTED data for NextYearSalaries.'


/******************************************************************
		Update NextYearSalaries50.ChangeFlag to insert
*******************************************************************/
UPDATE	MP
SET		[ChangeFlag] = 'I'
FROM	NextYearSalaries50 AS MP
		INNER JOIN NextYearSalaries AS CP	ON	CP.[EmployersID]	=	MP.[EmployersID]
											AND	CP.[PersonsID]		=	ISNULL(MP.[CampusPersonsID], 0)
WHERE	MP.[mapJobsID] = @intJobsID
AND		ISNULL(MP.[ChangeFlag], '') != 'I'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 71

		GOTO ERRORHANDLER
	END


PRINT	'Updated NextYearSalaries50.ChangeFlag to insert'


SET		@Range = 
			(
				SELECT 	COUNT(*)
				FROM	PendingPersCoverage50
				WHERE	[mapJobsID] = @intJobsID
				AND		ISNULL([ChangeFlag], '') = 'S'
			)


IF @Range > 0
	BEGIN
		/******************************************************************
				Set up PendingPersRecordID in PendingPersCoverage50 for 
				records that are going to be inserted starting with 1.
		*******************************************************************/
		create table #tmpppc
			  (
				[id_num] 			int 	IDENTITY(1, 1),
				[CampusPersonsID]	int,
				[PersonsCoverageID]	int,
				[ProductsID]		int
			  )


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 72

				GOTO ERRORHANDLER
			END


		PRINT	'create table #tmpppc'

		INSERT	INTO #tmpppc
				(
					[CampusPersonsID],
					[PersonsCoverageID],
					[ProductsID]
				)

		SELECT	PPC.[CampusPersonsID],
				PPC.[PersonsCoverageID],
				PPC.[ProductsID]
		FROM	PendingPersCoverage50 AS PPC
		WHERE	PPC.[mapJobsID] = @intJobsID
		ORDER BY
				[CampusPersonsID],
				[PersonsCoverageID],
				[ProductsID]


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 73

				GOTO ERRORHANDLER
			END


		PRINT	'INSERT	INTO #tmpppc'


		DECLARE	@iMaxPPCID		int


		EXEC dbo.stp_S_NewID	@FieldID 			= 	4,
								@Range 				= 	@Range,
								@PersonsID 			= 	0,
								@ProductsID 		= 	0,
								@EmployersID 		= 	0,
								@DependentsID 		= 	0,
								@PersonsCoverageID 	= 	0,
								@AuditLogonID 		= 	@AuditLogonID,
								@StartID 			= 	@StartID	OUTPUT,
								@EndID 				= 	@EndID		OUTPUT

		SET @iMaxPPCID = @StartID - 1


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 74

				GOTO ERRORHANDLER
			END


		PRINT	'stp_S_NewID	Get @iMaxPPCID'

		/*
		SELECT 	@iMaxAppPCID = MAX(AppPersonRecordID) + 1
		FROM 	AppPersonCoverage			

		EXEC [stp_MaxPersonCoverageID_CYSave] @iMaxPCID OUTPUT

		PRINT	'stp_MaxPersonCoverageID_CYSave	@iMaxPCID'
		*/

		UPDATE	PPC
		SET		[PendingPersRecordID] 		= 	t.[id_num] + @iMaxPPCID,
				[ChangeFlag]				=	'S'
		FROM	PendingPersCoverage50 AS PPC
				INNER JOIN #tmpppc AS t	ON	t.[CampusPersonsID]		=	PPC.[CampusPersonsID]
										AND	t.[PersonsCoverageID]	=	PPC.[PersonsCoverageID]
										AND	t.[ProductsID]			=	PPC.[ProductsID]
		WHERE	PPC.[mapJobsID] = @intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 75

				GOTO ERRORHANDLER
			END


		PRINT	'Update PendingPersRecordID'


		DROP TABLE #tmpppc


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 76

				GOTO ERRORHANDLER
			END


		PRINT	'DROP TABLE #tmpppc'


		/************************************************************
				Insert the Data into  -- PendingPersCoverage --
		************************************************************/
		INSERT	INTO PendingPersCoverage
				(
				[PendingPersRecordID],
				[PersonsCoverageID],
				[PersonsID],
				[ProductsID],
				[OptionsID],
				[EmployersID],
				[eeCoverageLevelsID],
				[CoverageBeginDate],
				[CoverageChangeDate],
				[CoverageEndDate],
				[TerminationAssignmentDate],
				[ProductStartDate],
				[CarrierStartDate],
				[CarrierTerminationDate],
				[ProdOptCovTerminationDate],
				[CoverageCostChangeDate],
				[PseudoSSN],
				[eeElectionTypeID],
				[eeEventID],
				[EventDate],
				[PCPName1],
				[PCPName2],
				[EstPCP1Patient],
				[EstPCP2Patient],
				[AssignmentDate],
				[PayPeriodCostPre],
				[PayPeriodCostPost],
				[GoalAmount],
				[MonthlyCostPre],
				[MonthlyCostPost],
				[MonthlyPremium],
				[Volume],
				[EmployerKey],
				[eeApprovalFlagID],
				[ApprovedBy],
				[ApprovalDate],
				[RejectionReason],
				[ProofDocument],
				[ProofSubmissionDate],
				[ProofRequiredDate],
				[Rate],
				[RatePer],
				[ProcessFlag],
				[TaxFlag],
				[BillingCode],
				[ReasonID],
				[ReasonText],
				[AppPersonRecordID],
				[PriorCoverageMonth],
				[DataChangeDate],
				[AuditLogonID]
				)
				(
				SELECT 	DISTINCT
						PPC.[PendingPersRecordID],                                          -- [PendingPersRecordID]
						PPC.[CampusPersonsCoverageID],                                      -- [CampusPersonsCoverageID]
						PPC.[CampusPersonsID],                                              -- [CampusPersonsID]
						PPC.[ProductsID],                                                   -- [ProductsID]
						PPC.[OptionsID],                                                    -- [OptionsID]
						PPC.[EmployersID],                                                  -- [EmployersID]
						PPC.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
						PPC.[CoverageBeginDate],                                            -- [CoverageBeginDate]
						PPC.[CoverageChangeDate],                                           -- [CoverageChangeDate]
						PPC.[CoverageEndDate],                                              -- [CoverageEndDate]
						PPC.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
						PPC.[ProductStartDate],                                             -- [ProductStartDate]
						PPC.[CarrierStartDate],                                             -- [CarrierStartDate]
						PPC.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
						PPC.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
						PPC.[CoverageCostChangeDate],                                       -- [CoverageCostChangeDate]
						PPC.[PseudoSSN],                                                    -- [PseudoSSN]
						PPC.[eeElectionTypeID],                                             -- [eeElectionTypeID]
						PPC.[eeEventID],                                                    -- [eeEventID]
						PPC.[EventDate],                                                    -- [EventDate]
						PPC.[PCPName1],                                                     -- [PCPName1]
						PPC.[PCPName2],                                                     -- [PCPName2]
						PPC.[EstPCP1Patient],                                               -- [EstPCP1Patient]
						PPC.[EstPCP2Patient],                                               -- [EstPCP2Patient]
						PPC.[AssignmentDate],                                               -- [AssignmentDate]
						PPC.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
						PPC.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
						PPC.[GoalAmount],                                                   -- [GoalAmount]
						PPC.[MonthlyCostPre],                                               -- [MonthlyCostPre]
						PPC.[MonthlyCostPost],                                              -- [MonthlyCostPost]
						PPC.[MonthlyPremium],                                               -- [MonthlyPremium]
						PPC.[Volume],                                                       -- [Volume]
						PPC.[EmployerKey],                                                  -- [EmployerKey]
						PPC.[eeApprovalFlagID],                                             -- [eeApprovalFlagID]
						PPC.[ApprovedBy],                                                   -- [ApprovedBy]
						PPC.[ApprovalDate],                                                 -- [ApprovalDate]
						PPC.[RejectionReason],                                              -- [RejectionReason]
						PPC.[ProofDocument],                                                -- [ProofDocument]
						PPC.[ProofSubmissionDate],                                          -- [ProofSubmissionDate]
						PPC.[ProofRequiredDate],                                            -- [ProofRequiredDate]
						PPC.[Rate],                                                         -- [Rate]
						PPC.[RatePer],                                                      -- [RatePer]
						PPC.[ProcessFlag],                                                  -- [ProcessFlag]
						PPC.[TaxFlag],                                                      -- [TaxFlag]
						PPC.[BillingCode],                                                  -- [BillingCode]
						PPC.[ReasonID],                                                     -- [ReasonID]
						PPC.[ReasonText],                                                   -- [ReasonText]
						PPC.[AppPersonRecordID],                                            -- [AppPersonRecordID]
						PPC.[PriorCoverageMonth],                                           -- [PriorCoverageMonth]
						GETDATE(),                                               		-- [DataChangeDate]
						PPC.[AuditLogonID]                                                 -- [AuditLogonID]
				FROM 	PendingPersCoverage50 AS PPC 
						INNER JOIN Persons50 AS P	ON	P.[mapJobsID]					=	PPC.[mapJobsID]
													AND	P.[EmployersID]					=	PPC.[EmployersID]
													AND	ISNULL(P.[CampusPersonsID], '')	=	ISNULL(PPC.[CampusPersonsID], '')
													AND	P.[ChangeFlag]		=	'I'
				WHERE	PPC.[mapJobsID] = @intJobsID
				AND		PPC.[CampusPersonsID] IS NOT NULL
				AND		PPC.[CampusPersonsCoverageID] IS NOT NULL
				AND		ISNULL(PPC.[ChangeFlag], '') != 'I'
				)
				ORDER BY
						PPC.[CampusPersonsID],
						PPC.[CampusPersonsCoverageID]


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 77

				GOTO ERRORHANDLER
			END


		PRINT	'INSERTED data for PendingPersCoverage.'
		
		
		/************************************************************
				Insert Data in PendingPersCoverageHistory
		************************************************************/
		
		/************************************************************
				Get UpdateNumber value
		************************************************************/
		SELECT	@mUpdateNumber = dual
		FROM	dual


		PRINT	'Get UpdateNumber value'
		
		INSERT	INTO PendingPersCoverageHistory
				(
				[PendingPersRecordID],
				[PersonsCoverageID],
				[PersonsID],
				[ProductsID],
				[OptionsID],
				[EmployersID],
				[eeCoverageLevelsID],
				[CoverageBeginDate],
				[CoverageChangeDate],
				[CoverageEndDate],
				[TerminationAssignmentDate],
				[ProductStartDate],
				[CarrierStartDate],
				[CarrierTerminationDate],
				[ProdOptCovTerminationDate],
				[CoverageCostChangeDate],
				[PseudoSSN],
				[eeElectionTypeID],
				[eeEventID],
				[EventDate],
				[PCPName1],
				[PCPName2],
				[EstPCP1Patient],
				[EstPCP2Patient],
				[AssignmentDate],
				[PayPeriodCostPre],
				[PayPeriodCostPost],
				[GoalAmount],
				[MonthlyCostPre],
				[MonthlyCostPost],
				[MonthlyPremium],
				[Volume],
				[EmployerKey],
				[eeApprovalFlagID],
				[ApprovedBy],
				[ApprovalDate],
				[RejectionReason],
				[ProofDocument],
				[ProofSubmissionDate],
				[ProofRequiredDate],
				[Rate],
				[RatePer],
				[ProcessFlag],
				[TaxFlag],
				[BillingCode],
				[ReasonID],
				[ReasonText],
				[AppPersonRecordID],
				[PriorCoverageMonth],
				[DataChangeDate],
				[AuditLogonID],
				[UpdateNumber],
				[HistoryDataChangeDate]
				)
				(
				SELECT 	DISTINCT
						PPC.[PendingPersRecordID],                                          -- [PendingPersRecordID]
						PPC.[PersonsCoverageID],                                      -- [PersonsCoverageID]
						PPC.[PersonsID],                                              -- [PersonsID]
						PPC.[ProductsID],                                                   -- [ProductsID]
						PPC.[OptionsID],                                                    -- [OptionsID]
						PPC.[EmployersID],                                                  -- [EmployersID]
						PPC.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
						PPC.[CoverageBeginDate],                                            -- [CoverageBeginDate]
						PPC.[CoverageChangeDate],                                           -- [CoverageChangeDate]
						PPC.[CoverageEndDate],                                              -- [CoverageEndDate]
						PPC.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
						PPC.[ProductStartDate],                                             -- [ProductStartDate]
						PPC.[CarrierStartDate],                                             -- [CarrierStartDate]
						PPC.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
						PPC.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
						PPC.[CoverageCostChangeDate],                                       -- [CoverageCostChangeDate]
						PPC.[PseudoSSN],                                                    -- [PseudoSSN]
						PPC.[eeElectionTypeID],                                             -- [eeElectionTypeID]
						PPC.[eeEventID],                                                    -- [eeEventID]
						PPC.[EventDate],                                                    -- [EventDate]
						PPC.[PCPName1],                                                     -- [PCPName1]
						PPC.[PCPName2],                                                     -- [PCPName2]
						PPC.[EstPCP1Patient],                                               -- [EstPCP1Patient]
						PPC.[EstPCP2Patient],                                               -- [EstPCP2Patient]
						PPC.[AssignmentDate],                                               -- [AssignmentDate]
						PPC.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
						PPC.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
						PPC.[GoalAmount],                                                   -- [GoalAmount]
						PPC.[MonthlyCostPre],                                               -- [MonthlyCostPre]
						PPC.[MonthlyCostPost],                                              -- [MonthlyCostPost]
						PPC.[MonthlyPremium],                                               -- [MonthlyPremium]
						PPC.[Volume],                                                       -- [Volume]
						PPC.[EmployerKey],                                                  -- [EmployerKey]
						PPC.[eeApprovalFlagID],                                             -- [eeApprovalFlagID]
						PPC.[ApprovedBy],                                                   -- [ApprovedBy]
						PPC.[ApprovalDate],                                                 -- [ApprovalDate]
						PPC.[RejectionReason],                                              -- [RejectionReason]
						PPC.[ProofDocument],                                                -- [ProofDocument]
						PPC.[ProofSubmissionDate],                                          -- [ProofSubmissionDate]
						PPC.[ProofRequiredDate],                                            -- [ProofRequiredDate]
						PPC.[Rate],                                                         -- [Rate]
						PPC.[RatePer],                                                      -- [RatePer]
						PPC.[ProcessFlag],                                                  -- [ProcessFlag]
						PPC.[TaxFlag],                                                      -- [TaxFlag]
						PPC.[BillingCode],                                                  -- [BillingCode]
						PPC.[ReasonID],                                                     -- [ReasonID]
						PPC.[ReasonText],                                                   -- [ReasonText]
						PPC.[AppPersonRecordID],                                            -- [AppPersonRecordID]
						PPC.[PriorCoverageMonth],                                           -- [PriorCoverageMonth]
						PPC.[DataChangeDate],                                            		-- [DataChangeDate]
						PPC.[AuditLogonID],                                                 -- [AuditLogonID]
						@mUpdateNumber,
						getdate()
				FROM 	PendingPersCoverage AS PPC 
				WHERE	PPC.[EmployersID] = @intEmployersID
				)
		
		
		

		/******************************************************************
				Update PendingPersCoverage50.ChangeFlag to insert
		*******************************************************************/
		UPDATE	MP
		SET		[ChangeFlag] = 'I'
		FROM	PendingPersCoverage50 AS MP
				INNER JOIN PendingPersCoverage AS CP	ON	CP.[EmployersID]			=	MP.[EmployersID]
														AND	CP.[PendingPersRecordID]	=	ISNULL(MP.[PendingPersRecordID], 0)
														AND	CP.[PersonsCoverageID]		=	ISNULL(MP.[CampusPersonsCoverageID], 0)
														AND	CP.[PersonsID]				=	ISNULL(MP.[CampusPersonsID], 0)
		WHERE	MP.[mapJobsID] = @intJobsID
		AND		ISNULL(MP.[ChangeFlag], '') != 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 78

				GOTO ERRORHANDLER
			END


		PRINT	'Updated PendingPersCoverage50.ChangeFlag to insert'
	END
	

/******************************************************************
		Set up PersonCOBCoverageID in PersonCOBCoverage for records 
		that are going to be inserted starting with 1.
*******************************************************************/
SET		@Range = 
			(
				SELECT 	COUNT(*)
				FROM	PersonCOBCoverage50
				WHERE	[mapJobsID] = @intJobsID
				AND		ISNULL([ChangeFlag], '') = 'S'
			)

IF @Range > 0
	BEGIN
		create table #tmpPCOB
			  (
				[id_num] 			int 	IDENTITY(1, 1),
				[CampusPersonsID]	int,
				[ProductsID]		int
			  )


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 79

				GOTO ERRORHANDLER
			END


		PRINT	'create table #tmpPCOB'

		INSERT	INTO #tmpPCOB
				(
					[CampusPersonsID]
				)

		SELECT	APC.[CampusPersonsID]
		FROM	PersonCOBCoverage50 AS APC
		WHERE	APC.[mapJobsID] = @intJobsID
		ORDER BY
				[CampusPersonsID]


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 80

				GOTO ERRORHANDLER
			END


		PRINT	'INSERT	INTO #tmpPCOB'


		DECLARE	@iMaxPCOBID		int


		EXEC dbo.stp_S_NewID	@FieldID 			= 	10,
								@Range 				= 	@Range,
								@PersonsID 			= 	0,
								@ProductsID 		= 	0,
								@EmployersID 		= 	0,
								@DependentsID 		= 	0,
								@PersonsCoverageID 	= 	0,
								@AuditLogonID 		= 	@AuditLogonID,
								@StartID 			= 	@StartID	OUTPUT,
								@EndID 				= 	@EndID		OUTPUT

		SET @iMaxPCOBID = @StartID - 1


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 81

				GOTO ERRORHANDLER
			END


		PRINT	'stp_S_NewID	Get @iMaxPCOBID'


		UPDATE	APC
		SET		[CampusPersonCOBCoverageID] 	= 	t.[id_num] + @iMaxPCOBID,
				[ChangeFlag]					=	'S'
		FROM	PersonCOBCoverage50 AS APC
				INNER JOIN #tmpPCOB AS t	ON	t.[CampusPersonsID]		=	APC.[CampusPersonsID]
		WHERE	APC.[mapJobsID] = @intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 82

				GOTO ERRORHANDLER
			END


		PRINT	'Update CampusPersonCOBCoverageID PersonCOBCoverage50'


		UPDATE	DCOB
		SET		[CampusPersonCOBCoverageID] 	= 	PCOB.[CampusPersonCOBCoverageID],
				[ChangeFlag]					=	'S'
		FROM	PersonCOBCoverage50 AS PCOB
				INNER JOIN DependentCOBCoverage50 AS DCOB	ON	DCOB.[mapJobsID]			=	PCOB.[mapJobsID]
															AND	DCOB.[PersonCOBCoverageID]	=	PCOB.[PersonCOBCoverageID]
		WHERE	DCOB.[mapJobsID] = @intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 83

				GOTO ERRORHANDLER
			END


		PRINT	'Update CampusPersonCOBCoverageID DependentCOBCoverage50'


		DROP TABLE #tmpPCOB


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 84

				GOTO ERRORHANDLER
			END


		PRINT	'DROP TABLE #tmpPCOB'
	

		/************************************************************
				Insert the Data into  -- PersonCOBCoverage50 --
		************************************************************/
		INSERT	INTO PersonCOBCoverage
				(
				[PersonCOBCoverageID],
				[PersonsID],
				[EmployersID],
				[PHLastName],
				[PHFirstName],
				[PHMiddleName],
				[PHSSN],
				[OICompanyName],
				[OIInsuranceType],
				[OIPlanName],
				[OIPolicyNumber],
				[OIRefQualifierID],
				[OICoverageLevel],
				[OIEffectiveDate],
				[OITerminationDate],
				[OtherEmpProdInsurance],
				[ResponsiblePayerSequence],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID]
				)
				(
				SELECT 	DISTINCT
						PCOB.[CampusPersonCOBCoverageID],                                    -- [CampusPersonCOBCoverageID]
						PCOB.[CampusPersonsID],                                              -- [CampusPersonsID]
						PCOB.[EmployersID],                                                  -- [EmployersID]
						PCOB.[PHLastName],                                                   -- [PHLastName]
						PCOB.[PHFirstName],                                                  -- [PHFirstName]
						PCOB.[PHMiddleName],                                                 -- [PHMiddleName]
						PCOB.[PHSSN],                                                        -- [PHSSN]
						PCOB.[OICompanyName],                                                -- [OICompanyName]
						PCOB.[OIInsuranceType],                                              -- [OIInsuranceType]
						PCOB.[OIPlanName],                                                   -- [OIPlanName]
						PCOB.[OIPolicyNumber],                                               -- [OIPolicyNumber]
						PCOB.[OIRefQualifierID],                                             -- [OIRefQualifierID]
						PCOB.[OICoverageLevel],                                              -- [OICoverageLevel]
						PCOB.[OIEffectiveDate],                                              -- [OIEffectiveDate]
						PCOB.[OITerminationDate],                                            -- [OITerminationDate]
						PCOB.[OtherEmpProdInsurance],                                        -- [OtherEmpProdInsurance]
						PCOB.[ResponsiblePayerSequence],                                     -- [ResponsiblePayerSequence]
						PCOB.[EmployerKey],                                                  -- [EmployerKey]
						GETDATE(),                                               			-- [DataChangeDate]
						PCOB.[AuditLogonID]                                                 -- [AuditLogonID]
				FROM 	PersonCOBCoverage50 AS PCOB
						INNER JOIN Persons50 AS P	ON	P.[mapJobsID]					=	PCOB.[mapJobsID]
													AND	ISNULL(P.[CampusPersonsID], 0)	=	ISNULL(PCOB.[CampusPersonsID], 0)
													AND	P.[ChangeFlag]					=	'I'
				WHERE	PCOB.[mapJobsID] = @intJobsID
				AND		PCOB.[CampusPersonCOBCoverageID] IS NOT NULL
				AND		ISNULL(PCOB.[ChangeFlag], '') != 'I'
				)
				ORDER BY
						PCOB.[CampusPersonsID],
						PCOB.[CampusPersonCOBCoverageID]


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 85

				GOTO ERRORHANDLER
			END


		PRINT	'Inserted PersonCOBCoverage50 data'


		/******************************************************************
				Update PersonCOBCoverage50.ChangeFlag to insert
		*******************************************************************/
		UPDATE	MP
		SET		[ChangeFlag] = 'I'
		FROM	PersonCOBCoverage50 AS MP
				INNER JOIN PersonCOBCoverage AS CP	ON	CP.[PersonsID]				=	ISNULL(MP.[CampusPersonsID], 0)
													AND	CP.[PersonCOBCoverageID]	=	ISNULL(MP.[CampusPersonCOBCoverageID], 0)
		WHERE	MP.[mapJobsID] = @intJobsID
		AND		ISNULL(MP.[ChangeFlag], '') != 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 86

				GOTO ERRORHANDLER
			END


		PRINT	'Updated PersonCOBCoverage50.ChangeFlag to insert'


		/************************************************************
				Insert the DependentCOBCoverage50 Data into Campus
		************************************************************/
		INSERT	INTO DependentCOBCoverage(
				[PersonsID],
				[DependentsID],
				[PersonCOBCoverageID],
				[CoverageBeginDate],
				[CoverageEndDate],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID]
				)
				(
				SELECT DISTINCT
						DCOB.[CampusPersonsID],                                              -- [CampusPersonsID]
						DCOB.[CampusDependentsID],                                           -- [CampusDependentsID]
						DCOB.[CampusPersonCOBCoverageID],                                    -- [CampusPersonCOBCoverageID]
						DCOB.[CoverageBeginDate],                                            -- [CoverageBeginDate]
						DCOB.[CoverageEndDate],                                              -- [CoverageEndDate]
						DCOB.[EmployerKey],                                                  -- [EmployerKey]
						GETDATE(),                                               		-- [DataChangeDate]
						DCOB.[AuditLogonID]                                                 -- [AuditLogonID]
				FROM 	DependentCOBCoverage50 AS DCOB 
						INNER JOIN Persons50 AS P				ON	P.[mapJobsID]								=	DCOB.[mapJobsID]
																AND	ISNULL(P.[CampusPersonsID], 0)				=	ISNULL(DCOB.[CampusPersonsID], 0)
																AND	P.[ChangeFlag]								=	'I'
						INNER JOIN Dependents50 AS D			ON	D.[mapJobsID]								=	DCOB.[mapJobsID]
																AND	ISNULL(D.[CampusDependentsID], 0)			=	ISNULL(DCOB.[CampusDependentsID], 0)
																AND	D.[ChangeFlag]								=	'I'
						INNER JOIN PersonCOBCoverage50 AS PCOB	ON	PCOB.[mapJobsID]							=	DCOB.[mapJobsID]
																AND	ISNULL(PCOB.[CampusPersonCOBCoverageID], 0)	=	ISNULL(DCOB.[CampusPersonCOBCoverageID], 0)
																AND	PCOB.[ChangeFlag]								=	'I'
				WHERE	DCOB.[mapJobsID] = @intJobsID
				AND		DCOB.[CampusPersonCOBCoverageID] IS NOT NULL
				AND		ISNULL(DCOB.[ChangeFlag], '') != 'I'
				)
				ORDER BY
						DCOB.[CampusPersonsID],
						DCOB.[CampusDependentsID],
						DCOB.[CampusPersonCOBCoverageID]


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 87

				GOTO ERRORHANDLER
			END


		PRINT	'Inserted DependentCOBCoverage50 data'


		/******************************************************************
				Update DependentCOBCoverage50.ChangeFlag to insert
		*******************************************************************/
		UPDATE	MP
		SET		[ChangeFlag] = 'I'
		FROM	DependentCOBCoverage50 AS MP
				INNER JOIN DependentCOBCoverage AS CP	ON	CP.[PersonsID]				=	ISNULL(MP.[CampusPersonsID], 0)
														AND	CP.[DependentsID]			=	ISNULL(MP.[CampusDependentsID], 0)
														AND	CP.[PersonCOBCoverageID]	=	ISNULL(MP.[CampusPersonCOBCoverageID], 0)
		WHERE	MP.[mapJobsID] = @intJobsID
		AND		ISNULL(MP.[ChangeFlag], '') != 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 89

				GOTO ERRORHANDLER
			END


		PRINT	'Updated DependentCOBCoverage50.ChangeFlag to insert'
	END


/************************************************************
		Insert the Data into  -- PersonsLevelCoverage --
************************************************************/
INSERT	INTO PersonsLevelCoverage
		(
		[PersonsCoverageID],
		[EmployersID],
		[PersonsID],
		[OptionsLevelsID],
		[LevelFlag],
		[LevelAmount],
		[EmployerKey],
		[DataChangeDate],
		[AuditLogonID]
		)
		(
		SELECT 	DISTINCT
				PLC.[CampusPersonsCoverageID],                                      -- [CampusPersonsCoverageID]
				PLC.[EmployersID],                                                  -- [EmployersID]
				PLC.[CampusPersonsID],                                              -- [CampusPersonsID]
				PLC.[OptionsLevelsID],                                              -- [OptionsLevelsID]
				PLC.[LevelFlag],                                                    -- [LevelFlag]
				PLC.[LevelAmount],                                                  -- [LevelAmount]
				PLC.[EmployerKey],                                                  -- [EmployerKey]
				PLC.[DataChangeDate],                                               -- [DataChangeDate]
				PLC.[AuditLogonID]                                                 -- [AuditLogonID]
		FROM 	PersonsLevelCoverage50 AS PLC 
				INNER JOIN AppPersonCoverage50 AS PC	ON	PC.[mapJobsID]								=	PLC.[mapJobsID]
														AND	ISNULL(PC.[CampusPersonsID], 0)				=	ISNULL(PLC.[CampusPersonsID], 0)
														AND	ISNULL(PC.[CampusPersonsCoverageID], 0)		=	ISNULL(PLC.[CampusPersonsCoverageID], 0)
														AND	PC.[ChangeFlag]								=	'I'
				-- Added to ensure records are all in the PersonCoverage Table due to FK restrictions														
				INNER JOIN PersonCoverage PPC			ON  PPC.[EmployersID] 							=	PC.[EmployersID]
														AND	PPC.[PersonsCoverageID]						=	PLC.[CampusPersonsCoverageID]
		WHERE	PLC.[mapJobsID] = @intJobsID
		AND		PLC.[CampusPersonsID] IS NOT NULL
		AND		PLC.[CampusPersonsCoverageID] IS NOT NULL
		AND		ISNULL(PLC.[ChangeFlag], '') != 'I'
		)
		ORDER BY
				PLC.[CampusPersonsID],
				PLC.[CampusPersonsCoverageID]


IF @@ERROR != 0 
	BEGIN
		SET @intError = 90

		GOTO ERRORHANDLER
	END


PRINT	'Inserted PersonsLevelCoverage data'


/************************************************************
		Insert the Data into  -- AppPersonsLevelCoverage --
************************************************************/
INSERT	INTO AppPersonsLevelCoverage
		(
		[PersonsCoverageID],
		[AppPersonCoverageID],
		[EmployersID],
		[PersonsID],
		[OptionsLevelsID],
		[LevelFlag],
		[LevelAmount],
		[EmployerKey],
		[DataChangeDate],
		[AuditLogonID]
		)
		(
		SELECT 	DISTINCT
				PLC.[CampusPersonsCoverageID],                                      -- [PersonsCoverageID]
				PC.[AppPersonRecordID],												-- [AppPersonCoverageID]
				PLC.[EmployersID],                                                  -- [EmployersID]
				PLC.[CampusPersonsID],                                              -- [CampusPersonsID]
				PLC.[OptionsLevelsID],                                              -- [OptionsLevelsID]
				PLC.[LevelFlag],                                                    -- [LevelFlag]
				PLC.[LevelAmount],                                                  -- [LevelAmount]
				PLC.[EmployerKey],                                                  -- [EmployerKey]
				PLC.[DataChangeDate],                                               -- [DataChangeDate]
				PLC.[AuditLogonID]                                                 -- [AuditLogonID]
		FROM 	PersonsLevelCoverage50 AS PLC 
				INNER JOIN AppPersonCoverage50 AS PC	ON	PC.[mapJobsID]								=	PLC.[mapJobsID]
														AND	ISNULL(PC.[CampusPersonsID], 0)				=	ISNULL(PLC.[CampusPersonsID], 0)
														AND	ISNULL(PC.[CampusPersonsCoverageID], 0)		=	ISNULL(PLC.[CampusPersonsCoverageID], 0)
														AND	PC.[ChangeFlag]								=	'I'
				-- Added to ensure records are all in the AppPersonCoverage Table due to FK restrictions														
				INNER JOIN AppPersonCoverage PPC		ON  PPC.[EmployersID] 							=	PC.[EmployersID]
														AND	PPC.[PersonsCoverageID]						=	PLC.[CampusPersonsCoverageID]
		WHERE	PLC.[mapJobsID] = @intJobsID
		AND		PLC.[CampusPersonsID] IS NOT NULL
		AND		PLC.[CampusPersonsCoverageID] IS NOT NULL
		AND		ISNULL(PLC.[ChangeFlag], '') != 'I'
		)
		ORDER BY
				PLC.[CampusPersonsID],
				PLC.[CampusPersonsCoverageID]


IF @@ERROR != 0 
	BEGIN
		SET @intError = 90

		GOTO ERRORHANDLER
	END


PRINT	'Inserted PersonsLevelCoverage data'

/******************************************************************
		Update PersonsLevelCoverage50.ChangeFlag to insert
*******************************************************************/
UPDATE	MP
SET		[ChangeFlag] = 'I'
FROM	PersonsLevelCoverage50 AS MP
		INNER JOIN PersonsLevelCoverage AS CP	ON	CP.[PersonsID]			=	ISNULL(MP.[CampusPersonsID], 0)
												AND	CP.[PersonsCoverageID]	=	ISNULL(MP.[CampusPersonsCoverageID], 0)
WHERE	MP.[mapJobsID] = @intJobsID
AND		ISNULL(MP.[ChangeFlag], '') != 'I'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 91

		GOTO ERRORHANDLER
	END

/******************************************************************
		Update PersonsLevelCoverage50.ChangeFlag to insert
*******************************************************************/
UPDATE	MP
SET		[ChangeFlag] = 'I'
FROM	PersonsLevelCoverage50 AS MP
		INNER JOIN AppPersonsLevelCoverage AS CP	ON	CP.[PersonsID]			=	ISNULL(MP.[CampusPersonsID], 0)
												AND	CP.[PersonsCoverageID]	=	ISNULL(MP.[CampusPersonsCoverageID], 0)
WHERE	MP.[mapJobsID] = @intJobsID
AND		ISNULL(MP.[ChangeFlag], '') != 'I'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 91

		GOTO ERRORHANDLER
	END

PRINT	'Updated PersonsLevelCoverage50.ChangeFlag to insert'


IF @intCreateLogon = 1
	BEGIN
		EXEC [dbo].[sp_utl_Census_Load_Create_Logon]	@intEmployersID, @intJobsID, @intTriggerByPassOn

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 92

				GOTO ERRORHANDLER
			END
	END
	

RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID


	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error! There was a Problem Update ChangeFlag in Persons50 to ''S''.'
			WHEN 2 	THEN 'Error! There was a Problem Executing stp_S_NewID for PersonsID.'
			WHEN 3 	THEN 'Error! There was a Problem Set up CampusPersonsID in Persons50 for records that are going to be inserted starting with 1.'
			WHEN 4 	THEN 'Error! There was a Problem Disable all trigger on Persons.'
			WHEN 5 	THEN 'Error! There was a Problem Insert the PERSON Data into Campus.'
			WHEN 6 	THEN 'Error! There was a Problem Enable all trigger on Persons.'
			WHEN 7 	THEN 'Error! There was a Problem Updating Person50.ChangeFlag to insert.'
			WHEN 8 	THEN 'Error! There was a Problem Updating CampusPersonsID PersonAdditionalInfo50.'
			WHEN 9 	THEN 'Error! There was a Problem Updating CampusPersonsID PersonInfoValue50.'
			WHEN 10	THEN 'Error! There was a Problem Updating CampusPersonsID PersonOrgDateValue50.'
			WHEN 11 THEN 'Error! There was a Problem Updating CampusPersonsID PersonOrgValue50.'
			WHEN 12 THEN 'Error! There was a Problem Updating CampusPersonsID PersonSalaryValue50'
			WHEN 13	THEN 'Error! There was a Problem Updating CampusPersonsID AppPersonCoverage50'
			WHEN 14	THEN 'Error! There was a Problem Updated CampusPersonsID PendingPersCoverage50'
			WHEN 15 THEN 'Error! There was a Problem Updated CampusPersonsID Dependents50'
			WHEN 16 THEN 'Error! There was a Problem Updated CampusPersonsID PersonCOBCoverage50'
			WHEN 17 THEN 'Error! There was a Problem Update CampusPersonsID PersonSalaryIllustration50'
			WHEN 18 THEN 'Error! There was a Problem Update CampusPersonsID BeneficiaryCoveragePercents50'
			WHEN 19 THEN 'Error! There was a Problem Update CampusPersonsID DependentCOBCoverage50.'
			WHEN 20 THEN 'Error! There was a Problem Update CampusPersonsID PersonsLevelCoverage50.'
			WHEN 21 THEN 'Error! There was a Problem Update CampusPersonsID NextYearSalaries50.'
			WHEN 22 THEN 'Error! There was a Problem Inserted PersonAdditionalInfo.'
			WHEN 23 THEN 'Error! There was a Problem Update PersonAdditionalInfo50.ChangeFlag to insert.'
			WHEN 24	THEN 'Error! There was a Problem Inserted PersonInfoValue.'
			WHEN 25	THEN 'Error! There was a Problem Update PersonInfoValue50.ChangeFlag to insert.'
			WHEN 26	THEN 'Error! There was a Problem Inserted PersonOrgDateValue.'
			WHEN 27	THEN 'Error! There was a Problem Update PersonOrgDateValue50.ChangeFlag to insert.'
			WHEN 28	THEN 'Error! There was a Problem Inserted PersonOrgValue.'
			WHEN 29	THEN 'Error! There was a Problem Update PersonOrgValue50.ChangeFlag to insert.'
			WHEN 30 THEN 'Error! There was a Problem Inserted PersonSalaryValue.'
			WHEN 31	THEN 'Error! There was a Problem Update PersonSalaryValue50.ChangeFlag to insert.'
			WHEN 32	THEN 'Error! There was a Problem Updated dual.'
			WHEN 33	THEN 'Error! There was a Problem stp_S_NewID	Get @iMaxAppPCID.'
			WHEN 34	THEN 'Error! There was a Problem Update MaxPersonCoverageID.'
			WHEN 35	THEN 'Error! There was a Problem Updated CampusPersonsCoverageID & AppPersonRecordID for PendingPersCoverage50 table.'
			WHEN 36	THEN 'Error! There was a Problem Updated CampusPersonsCoverageID & AppPersonRecordID for PendingPersCoverage50 table 2.'
			WHEN 37	THEN 'Error! There was a Problem Updated CampusPersonsCoverageID & AppPersonRecordID for AppDependentCoverage50 table.'
			WHEN 38	THEN 'Error! There was a Problem Updated CampusPersonsCoverageID for PersonsLevelCoverage50 table.'
			WHEN 39	THEN 'Error! There was a Problem Disable all trigger on AppPersonCoverage.'
			WHEN 40	THEN 'Error! There was a Problem Inserted AppPersonCoverage.'
			WHEN 41	THEN 'Error! There was a Problem Mark AppPersonCoverage50 record as inserted.'
			WHEN 42	THEN 'Error! There was a Problem Enable all trigger on AppPersonCoverage.'
			WHEN 43	THEN 'Error! There was a Problem stp_S_NewID Get MAX(DependentsID).'
			WHEN 44	THEN 'Error! There was a Problem DROP TABLE #tmp2.'
			WHEN 45	THEN 'Error! There was a Problem Disable all trigger on Dependents.'
			WHEN 46	THEN 'Error! There was a Problem Insert the Dependents50 Data into  Dependents.'
			WHEN 47	THEN 'Error! There was a Problem Enable all trigger on Dependents.'
			WHEN 48	THEN 'Error! There was a Problem Updated Dependents50.ChangeFlag to insert.'
			WHEN 49	THEN 'Error! There was a Problem Get UpdateNumber value.'
			WHEN 50	THEN 'Error! There was a Problem Inserted data into DependentsHistory.'
			WHEN 51	THEN 'Error! There was a Problem Update dual table.'
			WHEN 52	THEN 'Error! There was a Problem Update APPDEPENDENTCOVERAGE CampusDependentsID.'
			WHEN 53	THEN 'Error! There was a Problem Update BeneficiaryCoveragePercents50 CampusDependentsID.'
			WHEN 54	THEN 'Error! There was a Problem Update DependentsAdditionalInfo50 CampusDependentsID.'
			WHEN 55	THEN 'Error! There was a Problem Update DependentCOBCoverage50 CampusDependentsID.'
			WHEN 56	THEN 'Error! There was a Problem Inserted DependentsAdditionalInfo data.'
			WHEN 57	THEN 'Error! There was a Problem Updated DependentsAdditionalInfo50.ChangeFlag to insert.'
			WHEN 58	THEN 'Error! There was a Problem create table #tmp4.'
			WHEN 59	THEN 'Error! There was a Problem INSERT	INTO #tmp4.'
			WHEN 60 THEN 'Error! There was a Problem stp_S_NewID	Get iMaxDCID.'
			WHEN 61 THEN 'Error! There was a Problem stp_S_NewID	Get iMaxAppDepID.'
			WHEN 62	THEN 'Error! There was a Problem DROP TABLE #tmp4.'
			WHEN 64	THEN 'Error! There was a Problem Disable all trigger on AppDependentCoverage.'
			WHEN 65	THEN 'Error! There was a Problem Insert the AppDependentCoverage50 Data into  AppDependentCoverage.'
			WHEN 66	THEN 'Error! There was a Problem Updated AppDependentCoverage50.ChangeFlag to insert.'
			
			WHEN 67	THEN 'Error! There was a Problem INSERTED data for BeneficiaryCoveragePercents.'
			WHEN 68	THEN 'Error! There was a Problem INSERTED data for BeneficiaryCoveragePercents.'
			WHEN 69	THEN 'Error! There was a Problem Updated BeneficiaryCoveragePercents50.ChangeFlag to insert.'
			WHEN 70	THEN 'Error! There was a Problem INSERTED data for NextYearSalaries.'
			WHEN 71	THEN 'Error! There was a Problem Updated NextYearSalaries50.ChangeFlag to insert.'
			WHEN 72	THEN 'Error! There was a Problem create table #tmpppc.'
			WHEN 73	THEN 'Error! There was a Problem INSERT	INTO #tmpppc.'
			WHEN 74	THEN 'Error! There was a Problem stp_S_NewID	Get @iMaxPPCID.'
			WHEN 75	THEN 'Error! There was a Problem Update PendingPersRecordID.'
			WHEN 76	THEN 'Error! There was a Problem DROP TABLE #tmpppc.'
			WHEN 77	THEN 'Error! There was a Problem INSERTED data for PendingPersCoverage.'
			WHEN 78	THEN 'Error! There was a Problem Updated PendingPersCoverage50.ChangeFlag to insert.'
			WHEN 79	THEN 'Error! There was a Problem create table #tmpPCOB.'
			WHEN 80	THEN 'Error! There was a Problem INSERT	INTO #tmpPCOB.'
			WHEN 81	THEN 'Error! There was a Problem stp_S_NewID	Get @iMaxPCOBID.'
			WHEN 82	THEN 'Error! There was a Problem Update CampusPersonCOBCoverageID PersonCOBCoverage50.'
			WHEN 83	THEN 'Error! There was a Problem Update CampusPersonCOBCoverageID DependentCOBCoverage50.'
			WHEN 84	THEN 'Error! There was a Problem DROP TABLE #tmpPCOB.'
			WHEN 85	THEN 'Error! There was a Problem Inserted PersonCOBCoverage50 data.'
			WHEN 86	THEN 'Error! There was a Problem Updated PersonCOBCoverage50.ChangeFlag to insert.'
			WHEN 87	THEN 'Error! There was a Problem Inserted DependentCOBCoverage50 data.'
			WHEN 88	THEN 'Error! There was a Problem Inserted DependentCOBCoverage50 data'
			WHEN 89	THEN 'Error! There was a Problem Updated DependentCOBCoverage50.ChangeFlag to insert.'
			WHEN 90	THEN 'Error! There was a Problem Inserted PersonsLevelCoverage data.'
			WHEN 91	THEN 'Error! There was a Problem Updated PersonsLevelCoverage50.ChangeFlag to insert.'
			WHEN 92	THEN 'Error! There was a Problem Create Logon.'
			WHEN 93	THEN 'Error! There was a Problem Inserted PersonsHistory.'
			WHEN 94	THEN 'Error! There was a Problem create table #tmp1.'
			WHEN 95	THEN 'Error! There was a Problem INSERT	INTO #tmp1.'
			WHEN 96	THEN 'Error! There was a Problem stp_S_NewID	Get @iMaxPCID.'
			WHEN 97	THEN 'Error! There was a Problem create table #tmp2.'
			WHEN 98	THEN 'Error! There was a Problem INSERT	INTO #tmp2.'
			WHEN 99	THEN 'Error! There was a Problem UPDATE	Dependents50 CampusDependentsID.'
			WHEN 100 THEN 'Error! There was a Problem Update AppDepRecordID & CampusDependentCoveragesID for AppDependentCoverage50.'
			WHEN 101 THEN 'Error! There was a Problem Update AppDependentCoverage50 ChangeFlag.'
			WHEN 102 THEN 'Error! There was a Problem Update UserName & Password.'
			
			WHEN 103	THEN 'Error! There was a Problem INSERTING data for DependentCoverage.'
			WHEN 104	THEN 'Error! There was a Problem INSERTING AppPersonCoverageHistory.'
			ELSE 'UNDEFINED ERROR!'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

