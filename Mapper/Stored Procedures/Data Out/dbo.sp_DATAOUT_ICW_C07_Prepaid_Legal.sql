SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_ICW_C07_Prepaid_Legal    Script Date: 4/5/2002 10:25:33 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_ICW_C07_Prepaid_Legal]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_ICW_C07_Prepaid_Legal]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUT_ICW_C07_Prepaid_Legal](	@intEmployersID as int,
															@intJobsID 		as int)
AS

SET NOCOUNT ON

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 25
	SET 	@intJobsID 			= 329
*/

--Purge the data for the load
DELETE	
FROM	DataOutPLICC011PrepaidLegalParticipant
WHERE	mapJobsID = @intJobsID

DELETE	
FROM	DataOutPLICC011PrepaidLegalDependent
WHERE	mapJobsID = @intJobsID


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
				'0016004',
				'102158243',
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
		AND		(P.eePersonStatusID IN (4, 14))					-- This is 4==LOA, 14==Active
		AND 	(EL.LocationFlag = 0)							-- This is a non test locations
		)
		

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
		AND		(P.eePersonStatusID IN (4, 14))					-- This is 4==LOA, 14==Active
		AND 	(EL.LocationFlag = 0)							-- This is a non test locations
		)
	



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

