create procedure stage.sp_DATAOUT_Northside_C8_Prepaid_Legal(	@intEmployersID as int,
																@intJobsID 		as int)
AS

/******************************************************************
Purpose :   This will Populate The DataOutPLICC011PrepaidLegalParticipant and DataOutPLICC011PrepaidLegalDependent tables

Inputs  :   EmployersID			@mapEmployersId 
			JobID				@mapJobsId 
		
Returns :   None

Authors :	???			Created		???

			R. Collins	Modified	08/24/2005
									Removed TRUNCATE per TD #4018
									Added Comment block
									Added Error Handling
Notes:		

Sample:

DECLARE @intEmployersID 	int
DECLARE @intJobsID			int
SET 	@intEmployersID 	= 24
SET 	@intJobsID 			= 241


exec 	sp_DATAOUT_Northside_C8_Prepaid_Legal @intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError		int

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


SET NOCOUNT ON

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 24
	SET 	@intJobsID 			= 241
*/

--Purge the data for the load
DELETE FROM DataOutPLICC011PrepaidLegalParticipant WHERE [mapJobsID] = @intJobsID
DELETE FROM DataOutPLICC011PrepaidLegalDependent WHERE [mapJobsID] = @intJobsID

/************************************************************
--Insert new PERSON Data for DataOutPLICC011PrepaidLegalParticipant
************************************************************/
INSERT 	INTO DataOutPLICC011PrepaidLegalParticipant(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[PersonsID],
		[RecordType],
		[CoverageEffectiveDate],
		[LastName],
		[FirstName],
		[MiddleInitial],
		[Address],
		[Address2],
		-- [Address3],
		[City],
		[State],
		[PostalCode],
		[MemberNumber],
		[DateOfBirth],
		[HomePhone],
		[WorkPhone],
		-- [WorkPhoneExtension],
		[GroupNumber],
		[AgentOfRecord],
		[CoverageType],
		-- [Filler],
		[Alternate1]
		-- [AlternateDate1],
		-- [AlternateData1],
		-- [AlternateFlag1],
		-- [AlternateFlag2],
		-- [AlternateInd],
		-- [ErrorFlag],
		-- [ActionFlag]
		)
		(SELECT DISTINCT P.[mapEmployersID],
				P.[mapJobsID],
				P.[mapFileLoadLogID],
				P.[PersonsID],
				'M',
				PC.[CoverageBeginDate],
				P.[LastName],
				P.[FirstName],
				P.[MiddleName],
				P.[Address],
				P.[Address2],
				-- [Address3],
				P.[City],
				P.[State],
				P.[Zip],
				P.[SSN],
				P.[DateOfBirth],
				P.[HomePhone],
				P.[WorkPhone],
				-- [WorkPhoneExtension],
				'0008004',
				'',
				'F',
				-- [Filler],
				'000000000'			-- [Alternate1],
				-- [AlternateDate1],
				-- [AlternateData1],
				-- [AlternateFlag1],
				-- [AlternateFlag2],
				-- [AlternateInd],
				-- [ErrorFlag],
				-- [ActionFlag] 
		FROM 	Persons AS P 
					INNER JOIN camEmployers AS E ON E.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
					INNER JOIN PersonCoverage AS PC ON PC.mapEmployersID = P.mapEmployersID
						AND PC.mapJobsID = P.mapJobsID
						AND PC.PersonsID = P.PersonsID
					INNER JOIN camProducts AS PROD ON PROD.EmployersID = E.EmployersID
						AND PROD.ProductsID = PC.ProductsID
					INNER JOIN camOptions AS OPT ON OPT.EmployersID = E.EmployersID
						AND OPT.ProductsID = PC.ProductsID
						AND OPT.OptionsID = PC.OptionsID
					INNER JOIN camEmployersLocation EL ON EL.EmployersID = E.EmployersID
						AND EL.EmployersLocationID = P.EmployersLocationID
		WHERE 	P.mapEmployersID = @intEmployersID
		AND 	P.mapJobsID = @intJobsID
		AND		(
				(PROD.EmployerKey = '30') AND					-- This is Group Life Product
				(OPT.EmployerKey = '1')							-- This is Prepaid Legal Services Option
				)
		AND		(P.eePersonStatusID IN (10, 14))				-- This is 10==LOA with Pay, 14==Active
--		AND		(P.eeClassID IN (3, 12, 23, 24))				-- This is 1==Full Time, 2==Part Time Subsidized, 3==Part Time Unsubsidized, 4==Agents
--		AND 	(CHARINDEX('-', EL.EmployerKey, 1) = 0)			-- This is a temporary fix for test locations
		AND 	(EL.LocationFlag = 0)							-- This is a non test locations
		)

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END		

/************************************************************
--Insert new DEPENDENT Data for DataOutPLICC011PrepaidLegalDependent
************************************************************/
INSERT 	INTO DataOutPLICC011PrepaidLegalDependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[PersonsID],
		[DependentsID],
		[RecordType],
		[MemberNumber],
		[LastName],
		[FirstName],
		[MiddleInitial],
		[DateOfBirth],
		[RelationshipID],
		-- [Filler],
		[Alternate1]
		-- [AlternateDate1],
		-- [AlternateData1],
		-- [AlternateFlag1],
		-- [AlternateFlag2],
		-- [AlternateInd],
		-- [ErrorFlag],
		-- [ActionFlag]
		)
		(SELECT DISTINCT P.[mapEmployersID],
				P.[mapJobsID],
				P.[mapFileLoadLogID],
				P.[PersonsID],
				D.[DependentsID],
				'D',
				P.[SSN],
				D.[LastName],
				D.[FirstName],
				D.[MiddleName],
				D.[DateOfBirth],
				CASE D.[eeDependentRelationID]
					WHEN 2 THEN 'S'
					ELSE 'D'
				END,
				-- [Filler],
				'000000000'				-- [Alternate1],
				-- [AlternateDate1],
				-- [AlternateData1],
				-- [AlternateFlag1],
				-- [AlternateFlag2],
				-- [AlternateInd],
				-- [ErrorFlag],
				-- [ActionFlag] 

		FROM 	Persons AS P 
					INNER JOIN camEmployers AS E ON E.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
					INNER JOIN PersonCoverage AS PC ON PC.mapEmployersID = P.mapEmployersID
						AND PC.mapJobsID = P.mapJobsID
						AND PC.PersonsID = P.PersonsID
					INNER JOIN Dependents AS D ON D.mapEmployersID = P.mapEmployersID
						AND D.mapJobsID = P.mapJobsID
						AND D.PersonsID = P.PersonsID
					INNER JOIN DependentCoverage AS DC ON DC.mapEmployersID = D.mapEmployersID
						AND DC.mapJobsID = D.mapJobsID
						AND DC.DependentsID = D.DependentsID
						AND DC.PersonsCoverageID = PC.PersonsCoverageID
					INNER JOIN camProducts AS PROD ON PROD.EmployersID = E.EmployersID
						AND PROD.ProductsID = PC.ProductsID
					INNER JOIN camOptions AS OPT ON OPT.EmployersID = E.EmployersID
						AND OPT.ProductsID = PC.ProductsID
						AND OPT.OptionsID = PC.OptionsID
					INNER JOIN camEmployersLocation EL ON EL.EmployersID = E.EmployersID
						AND EL.EmployersLocationID = P.EmployersLocationID
		WHERE 	P.mapEmployersID = @intEmployersID
		AND 	P.mapJobsID = @intJobsID
		AND		(
				(PROD.EmployerKey = '30') AND					-- This is Group Life Product
				(OPT.EmployerKey = '1')							-- This is Prepaid Legal Services Option
				)
		AND		(P.eePersonStatusID IN (10, 14))				-- This is 10==LOA with Pay, 14==Active
--		AND		(P.eeClassID IN (3, 12, 23, 24))				-- This is 1==Full Time, 2==Part Time Subsidized, 3==Part Time Unsubsidized, 4==Agents
--		AND 	(CHARINDEX('-', EL.EmployerKey, 1) = 0)			-- This is a temporary fix for test locations
		AND 	(EL.LocationFlag = 0)							-- This is a non test locations
		)
	

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem inserting records into the DataOutPLICC011PrepaidLegalParticipant table'
			WHEN 2 THEN 'Error There was a Problem inserting records into the DataOutPLICC011PrepaidLegalDependent table'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
