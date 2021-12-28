create procedure stage.sp_DATAOUT_Bombardier_C02_PMHM
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The Bombardier_C02_PMHM table

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Hung Bui	Created		12/15/2002
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 28
	SET @intJobsID 				= 325
	SET	@intFileLoadLogID		= -1
*/

SET NOCOUNT ON

-- Delete the DataOut Bombardier C02 Table
DELETE
FROM	DataOutBombardierC02Subscriber
WHERE	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert new PERSON Data into DataOutBombardierC02Subscriber
************************************************************/
INSERT	INTO DataOutBombardierC02Subscriber(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[EmployeeSSN],
		[MemberSSN],
		[MemberFirstName],
		[MemberLastName],
		[MemberAddress],
		[MemberCity],
		[MemberState],
		[MemberZipCode],
		[MemberDateOfBirth],
		[EffectiveDate],
		[PlanGroupNumber],
		[OptionLocation],
		[CompanyNumber],
		[TerminationDate],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT
				P.[mapEmployersID],                                             -- [mapEmployersID]
				P.[mapJobsID],                                                  -- [mapJobsID]
				P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                   -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                            		-- [PersonsMapperID]
				Null,                                                    		-- [DependentsMapperID]
				P.[MapperID],                                                   -- [MapperID]
				P.[SSN],                                                		-- [EmployeeSSN]
				P.[SSN],                                                  		-- [MemberSSN]
				P.[FirstName],                                            		-- [MemberFirstName]
				P.[LastName],                                             		-- [MemberLastName]
				P.[Address] + ' ' + P.[Address2],                               -- [MemberAddress]
				P.[City],                                                 		-- [MemberCity]
				P.[State],                                                		-- [MemberState]
				P.[Zip],                                              			-- [MemberZipCode]
				CAST(P.[DateOfBirth] AS varchar),                               -- [MemberDateOfBirth]
				CAST(PC.[CoverageChangeDate] AS varchar),                       -- [EffectiveDate]
				OPT.[EmployerKey],                                            	-- [PlanGroupNumber]
				Null,                                                    		-- [OptionLocation]
				COFV.[EmployerKey],                                             -- [CompanyNumber]
				CAST(PC.[CoverageEndDate] AS varchar),                          -- [TerminationDate]
				Null,                                                    		-- [ErrorFlag]
				Null                                                    		-- [ActionFlag]
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN PersonOrgValue45 AS OFV
					ON OFV.[PersonsID] = P.[PersonsID]
				INNER JOIN camOrgFieldsValues31 AS COFV
					ON COFV.[OrgFieldID] = OFV.[OrgField6ID]
				INNER JOIN PersonCoverage45 AS PC
					ON PC.PersonsID = P.PersonsID
					AND PC.PersonsID = P.PersonsID
				INNER JOIN camProducts AS PROD
					ON PROD.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS OPT
					ON OPT.ProductsID = PC.ProductsID
					AND OPT.OptionsID = PC.OptionsID
		WHERE 	P.mapJobsID = @intJobsID
		AND 	CEL.[LocationFlag] = 0
		AND		(CAST(PROD.EmployerKey AS int) = 1)					-- 1	==	Medical/Dental/Vision/RX
		AND		OPT.[OptOutFlag] = 0								-- 0	==	Not Opt Out
		)
		
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert new DEPENDENT Data into DataOutBombardierC02Subscriber
************************************************************/
INSERT	INTO DataOutBombardierC02Subscriber(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[EmployeeSSN],
		[MemberSSN],
		[MemberFirstName],
		[MemberLastName],
		[MemberAddress],
		[MemberCity],
		[MemberState],
		[MemberZipCode],
		[MemberDateOfBirth],
		[EffectiveDate],
		[PlanGroupNumber],
		[OptionLocation],
		[CompanyNumber],
		[TerminationDate],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT
				D.[mapEmployersID],                                             -- [mapEmployersID]
				D.[mapJobsID],                                                  -- [mapJobsID]
				D.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                   -- [RecordID]
				D.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                            		-- [PersonsMapperID]
				D.[MapperID],                                                   -- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				P.[SSN],                                                		-- [EmployeeSSN]
				D.[SSN],                                                  		-- [MemberSSN]
				D.[FirstName],                                            		-- [MemberFirstName]
				D.[LastName],                                             		-- [MemberLastName]
				D.[Address] + ' ' + D.[Address2],                               -- [MemberAddress]
				D.[City],                                                 		-- [MemberCity]
				D.[State],                                                		-- [MemberState]
				D.[Zip],                                              			-- [MemberZipCode]
				CAST(D.[DateOfBirth] AS varchar),                               -- [MemberDateOfBirth]
				CAST(DC.[CoverageChangeDate] AS varchar),                       -- [EffectiveDate]
				OPT.[EmployerKey],                                            	-- [PlanGroupNumber]
				Null,                                                    		-- [OptionLocation]
				COFV.[EmployerKey],                                             -- [CompanyNumber]
				CAST(DC.[CoverageEndDate] AS varchar),                          -- [TerminationDate]
				Null,                                                    		-- [ErrorFlag]
				Null                                                    		-- [ActionFlag]
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN PersonOrgValue45 AS OFV
					ON OFV.[PersonsID] = P.[PersonsID]
				INNER JOIN camOrgFieldsValues31 AS COFV
					ON COFV.[OrgFieldID] = OFV.[OrgField6ID]
				INNER JOIN PersonCoverage45 AS PC
					ON PC.PersonsID = P.PersonsID
					AND PC.PersonsID = P.PersonsID
				INNER JOIN camProducts AS PROD
					ON PROD.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS OPT
					ON OPT.ProductsID = PC.ProductsID
					AND OPT.OptionsID = PC.OptionsID
				INNER JOIN Dependents45 AS D
					ON D.[PersonsID] = P.[PersonsID]
				INNER JOIN DependentCoverage45 AS DC
					ON DC.[DependentsID] = D.[DependentsID]
					AND DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
		WHERE 	P.mapJobsID = @intJobsID
		AND 	CEL.[LocationFlag] = 0
		AND		(CAST(PROD.EmployerKey AS int) = 1)					-- 1	==	Medical/Dental/Vision/RX
		AND		OPT.[OptOutFlag] = 0								-- 0	==	Not Opt Out
		)
		
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Delete the DataOutBombardierC02Subscriber Table.'
			WHEN 2 THEN 'Error There was a Problem Insert new PERSON Data into DataOutBombardierC02Subscriber.'
			WHEN 3 THEN 'Error There was a Problem Insert new DEPENDENT Data into DataOutBombardierC02Subscriber.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
