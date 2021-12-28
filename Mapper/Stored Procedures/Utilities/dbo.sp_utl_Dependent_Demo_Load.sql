--EXEC DBA.StageToDBO

if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_utl_Dependent_Demo_Load]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_utl_Dependent_Demo_Load]
GO


CREATE PROCEDURE [STAGE].[sp_utl_Dependent_Demo_Load]
		(	
			@intEmployersID		as int,
			@intJobsID 			as int,
			@intAuditLogonID	as int
		)

AS

/******************************************************************
Purpose :	This Proc will load Census data into Campus using Bulk update

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Gopala					06/11/2008

History:	

 Notes:		
			Tables to be loaded (from DependentsSync)
				Dependents
				DependentsHistory
			1) We need to make sure to insert history information for tables that we disabled the triggers.
			
			Steps:
			- Mark as Null all DependentOrder for Dependents to be Inserted. We need to update them with new DependentOrder
			- Get Range for DependentID for new Dependents
			- Update DependentOrder with New DependentOrder
			- Disable trigger in Dependents table (not used)
			- Insert records into Dependents table
			- Enable trigger in the Dependents table (not used)
			- Insert records into DependentsHistory table
			

FieldID	FieldName					Table
	1	DependentsID				Dependents


Sample:
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@mUpdateNumber	money

DECLARE	@Range		int
DECLARE	@StartID		int
DECLARE	@EndID		int


/*
DECLARE	@intEmployersID as 	int, 
		@intJobsID 		as 	int,
		@intScub		as	int,
		@AuditLogonID as	int

SELECT	@intEmployersID = 119, 
		@intJobsID 		= 1236,
		@intScub 		= 1,
		@AuditLogonID = -13
*/

/******************************************************************
		Remove DependentOrder for Dependents to be inserted. We
		will calculate new Dependents Order for these records.
*******************************************************************/

		UPDATE  DS
		SET DependentOrder = NULL
		FROM	DependentsSync DS
		WHERE	DS.[mapJobsID] = @intJobsID
		AND		ISNULL(DS.[ChangeFlag], '') = 'I'
		
/******************************************************************
		Add MAX(DependentOrder) to DependentOrder in DependentsSync 
		for records that are going to be inserted (I)
*******************************************************************/
		CREATE TABLE #tmpDepOrder
			  (
				[id_num] 			int 	IDENTITY(1, 1),
				[PersonsID]			int,
				[MaxDependentOrder]	int
			  )

		INSERT INTO #tmpDepOrder
		
		SELECT 	DS.PersonsID, Max(ISNULL(D.[DependentOrder],0)) + 1
		FROM	DependentsSync DS
				LEFT JOIN Dependents D
						ON	D.PersonsID = DS.CampusPersonsID
		WHERE	DS.[mapJobsID] = @intJobsID
		AND		ISNULL(DS.[ChangeFlag], '') = 'I'
		GROUP BY DS.PersonsID


/******************************************************************
		Update DependentsSync table with DependentOrder 
		for records that are going to be inserted (I)
*******************************************************************/
DECLARE	@maxi	int
DECLARE	@i	int
DECLARE	@j	int
DECLARE @totalDep int
DECLARE @startDep int
DECLARE @tpersonID int
DECLARE @tdependentID int


SET @i = 1
SET @maxi = 
			(
				SELECT 	COUNT(*) + 1
				FROM	DependentsSync DS
				WHERE	DS.[mapJobsID] = @intJobsID
				AND		ISNULL(DS.[ChangeFlag], '') = 'I'
			)
			
WHILE @i < @maxi
	BEGIN

	SET		@startDep = 
					(SELECT MaxDependentOrder
					FROM #tmpDepOrder t
					WHERE t.[id_num] = @i)

	SET		@tpersonID = 
					(SELECT PersonsID
					FROM #tmpDepOrder t
					WHERE t.[id_num] = @i)

	SET		@totalDep = 
					(SELECT COUNT(*)
					FROM DependentsSync DS
					WHERE DS.PersonsID = @tpersonID
					AND DS.ChangeFlag='I')

	SET @j = 0
	WHILE @j < @totalDep
		BEGIN
		SET @tdependentID = 
						(SELECT TOP 1 DS.DependentsID
						FROM DependentsSync DS
						WHERE DependentOrder IS NULL)
		
		UPDATE 	DS
		SET 	DependentOrder = @startDep
		FROM 	DependentsSync DS
		WHERE 	DS.DependentsID 	= 	@tdependentID 
		
		SET @j = @j + 1
	END
	
	SET @i = @i + 1
END

DROP TABLE #tmpDepOrder
			
/******************************************************************
		Add MAX(DependentsID) to CampusDependentsID in DependentsSync for records 
		that are going to be inserted (I)
*******************************************************************/
DECLARE	@iMaxDepID	int


SET		@Range = 
			(
				SELECT 	COUNT(*)
				FROM	DependentsSync
				WHERE	[mapJobsID] = @intJobsID
				AND		ISNULL([ChangeFlag], '') = 'I'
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
								@AuditLogonID 		= 	@intAuditLogonID,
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


		/******************************************************************
				Set up CampusDependentsID in DependentsSync for records that are
				going to be inserted.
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


		INSERT	INTO #tmp2
				(
					[PersonsID],
					[DependentsID]
				)
		SELECT	
				MP.[CampusPersonsID],
				MP.[DependentsID]
		FROM	DependentsSync AS MP
		WHERE	MP.[mapJobsID] = @intJobsID
		AND		ISNULL(MP.[ChangeFlag], '') = 'I'
		ORDER BY	
				MP.[CampusPersonsID],
				MP.[DependentsID]


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 98

				GOTO ERRORHANDLER
			END

		UPDATE 	MP
		SET		[CampusDependentsID]	=	t.[id_num] + @iMaxDepID
		FROM	DependentsSync AS MP
				INNER JOIN #tmp2 AS t	ON	t.[PersonsID]		=	MP.[CampusPersonsID]
										AND	t.[DependentsID]	=	MP.[DependentsID]
		WHERE	MP.[mapJobsID] = @intJobsID
		AND		ISNULL(MP.[ChangeFlag], '') = 'I'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 99

				GOTO ERRORHANDLER
			END


		DROP TABLE #tmp2


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 44

				GOTO ERRORHANDLER
			END


		/******************************************************************
				Insert new Dependent Order for Dependents who are not 
				Spouse or Domestic Partner
		*******************************************************************/
/*
		create table #tmp3
			  (
				[id_num] 		int 	IDENTITY(1, 1),
				[PersonsID]		int,
				[DependentsID]	int
			  )

		INSERT	INTO #tmp3
				(
					[PersonsID],
					[DependentsID]
				)
		SELECT	
				DS.[CampusPersonsID],
				DS.[DependentsID]
		FROM	DependentsSync AS DS
		WHERE	DS.[mapJobsID] = @intJobsID
		ORDER BY	
				DS.[CampusPersonsID],
				DS.[DependentsID]
*/
		/******************************************************************
				Disable all trigger on Dependents
		*******************************************************************/
/*
		ALTER TABLE Dependents 
			DISABLE TRIGGER 
				ALL


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 45

				GOTO ERRORHANDLER
			END
*/
		/************************************************************
				Insert the DependentsSync Data into  Dependents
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
				[VerificationChangeDate]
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
						GETDATE(),                                               			-- [DataChangeDate]
						D.[AuditLogonID],                                                 -- [AuditLogonID]
						ISNULL(D.[VerificationFlag],0),									 -- [VerificationFlag]
						ISNULL(D.[VerificationChangeDate],GETDATE()	)					 -- [VerificationChangeDate]
				FROM 	DependentsSync AS D 
						INNER JOIN Persons AS P	
													ON	P.[EmployersID]	=	D.[EmployersID]
													AND	P.[PersonsID]	=	D.[CampusPersonsID]
				WHERE	D.[mapJobsID] = @intJobsID
				AND		D.[CampusPersonsID] IS NOT NULL
				AND		ISNULL(D.[ChangeFlag], '') = 'I'
				)

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 46

				GOTO ERRORHANDLER
			END
	END

		/******************************************************************
				Update the DependentsSync Data into  Dependents
		*******************************************************************/

		UPDATE D
		SET 
--			[DependentsID] 				=	DS.[CampusDependentsID],                        -- [CampusDependentsID]
--			[PersonsID] 				=	DS.[CampusPersonsID],                           -- [CampusPersonsID]
--			[EmployersID] 				=	DS.[EmployersID],                               -- [EmployerID]
--			[MapperID] 					=	-- DS.[MapperID],                               -- [MapperID]
--			[DependentOrder] 			=	DS.[DependentOrder],                            -- [DependentOrder]
			[IsBeneficiary] 			=	DS.[IsBeneficiary],                             -- [IsBeneficiary]
			[FirstName] 				=	DS.[FirstName],                                 -- [FirstName]
			[MiddleName] 				=	DS.[MiddleName],                                -- [MiddleName]
			[LastName] 					=	DS.[LastName],                                  -- [LastName]
			[NameSuffix] 				=	DS.[NameSuffix],                                -- [NameSuffix]
			[eeGenderID] 				=	DS.[eeGenderID],                                -- [eeGenderID]
			[SSN] 						=	DS.[SSN],                                       -- [SSN]
			[TaxID] 					=	DS.[TaxID],                                     -- [TaxID]
			[DateOfBirth] 				=	DS.[DateOfBirth],                               -- [DateOfBirth]
			[eeMaritalStatusID] 		=	DS.[eeMaritalStatusID],                         -- [eeMaritalStatusID]
			[Title] 					=	DS.[Title],                                     -- [Title]
			[Email] 					=	DS.[Email],                                     -- [Email]
			[SameAddressAsPerson] 		=	DS.[SameAddressAsPerson],                       -- [SameAddressAsD.rson]
			[Address] 					=	DS.[Address],                                   -- [Address]
			[Address2] 					=	DS.[Address2],                                  -- [Address2]
			[City] 						=	DS.[City],                                      -- [City]
			[State] 					=	DS.[State],                                     -- [State]
			[Zip] 						=	DS.[Zip],                                       -- [ZipCode.
			[County] 					=	DS.[County],                                    -- [County]
			[Country] 					=	DS.[Country],                                   -- [Country]
			[HideUnhideFlag] 			=	DS.[HideUnhideFlag],                            -- [HideUnhideFlag]
			[HomePhone] 				=	DS.[HomePhone],                                 -- [HomePhone]
			[WorkPhone] 				=	DS.[WorkPhone],                                 -- [WorkPhone]
			[DeathDate] 				=	DS.[DeathDate],                                 -- [DeathDate]
			[MedicareABeginDate] 		=	DS.[MedicareABeginDate],                        -- [MedicareABeginDate]
			[MedicareAEndDate] 			=	DS.[MedicareAEndDate],                          -- [MedicareAEndDate]
			[MedicareBBeginDate] 		=	DS.[MedicareBBeginDate],                        -- [MedicareBBeginDate]
			[MedicareBEndDate] 			=	DS.[MedicareBEndDate],                          -- [MedicareBEndDate]
			[MedicareNumber] 			=	DS.[MedicareNumber],                            -- [MedicareNumber]
			[MedicareReason] 			=	DS.[MedicareReason],                            -- [MedicareReason]
			[eeDependentRelationID] 	=	DS.[eeDependentRelationID],                     -- [eeDependentRelationID]
			[eeDependentstatusID] 		=	DS.[eeDependentstatusID],                       -- [eeDependentstatusID]
			[eeSalutationID] 			=	DS.[eeSalutationID],                            -- [eeSalutationID]
			[EmployerKey] 				=	DS.[EmployerKey],                               -- [EmployerKey]
			[DataChangeDate] 			=	GETDATE(),                             			-- [DataChangeDate]
			[AuditLogonID] 				=	DS.[AuditLogonID],                             	-- [AuditLogonID]
			[VerificationFlag] 			=	ISNULL(DS.[VerificationFlag],0),				-- [VerificationFlag]
			[VerificationChangeDate]	=	ISNULL(DS.[VerificationChangeDate],GETDATE())	-- [VerificationChangeDate]

		FROM	Dependents D
						INNER JOIN 	DependentsSync AS DS 	ON	DS.[EmployersID]		=	D.[EmployersID]
															AND	DS.[CampusPersonsID]	=	D.[PersonsID]
															AND DS.[EmployerKey]		=	D.[EmployerKey] --Change to ExternalKey
															AND	DS.[ChangeFlag]			=	'U'
						INNER JOIN Persons AS P		
													ON	P.[EmployersID]	=	D.[EmployersID]
													AND	P.[PersonsID]	=	D.[PersonsID]
				WHERE	DS.[mapJobsID] = @intJobsID
				AND		DS.[CampusPersonsID] IS NOT NULL

		/******************************************************************
				Enable all trigger on Dependents
		*******************************************************************/
/*
		ALTER TABLE Dependents 
			ENABLE TRIGGER 
				ALL


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 47

				GOTO ERRORHANDLER
			END
*/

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
				[UpdateNumber],
				[HistoryDataChangeDate]
				)
				(
				SELECT DISTINCT
						P.[CampusDependentsID],                                           -- [CampusDependentsID]
						P.[CampusPersonsID],                                              -- [CampusPersonsID]
						P.[EmployersID],                                                  -- [EmployerID]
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
						@mUpdateNumber,													-- [UpdateNumber],
						GETDATE()														-- [HistoryDataChangeDate]
						FROM		DependentsSync AS P 
						WHERE	P.[mapEmployersID] = @intEmployersID
						AND		P.[mapJobsID]	= @intJobsID
						AND		P.[ChangeFlag]			IN ('I','U')
				)


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 50

				GOTO ERRORHANDLER
			END


		UPDATE	dual
		SET		dual	=	@mUpdateNumber + .0001


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 51

				GOTO ERRORHANDLER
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

