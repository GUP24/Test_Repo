SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_Ptek_C02_Metlife    Script Date: 4/5/2002 10:25:34 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_Ptek_C02_Metlife]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_Ptek_C02_Metlife]
GO

CREATE PROCEDURE [dbo].[sp_DATAOUT_Ptek_C02_Metlife] 
	(
		@intEmployersID as int,
		@intJobsID 		as int
	)

AS

/******************************************************************
Purpose :	This Proc will Track the Changes for Euro C04 FSA Mediplan file


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	?????					??/??/????

History:	Thuy Bui			04/22/2004	Add second address line to file in field Care of address in position 171 and is 32 bytes long for Address2.

			Nathan Johnson		02/16/2005	Changed mapping of 'CoverageStartDate1' to use CoverageChangeDate instead
											of CoverageBeginDate per TD #3220.
										
			Thuy Bui			11/03/2006	TD #1816
											Mapper s/ not send existing DC information if the EC.CoverageLevelsID == 1.

Notes:		

Sample:

exec 	sp_DATAOUT_Ptek_C02_Metlife	1, 106
*******************************************************************/

DECLARE @varTableName 	varchar(30) 
DECLARE @varSQL 	varchar(1000)
DECLARE @intCvgCntr 	int
DECLARE @varCvgName 	varchar(30) 

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 1
	SET @intJobsID 				= 106
*/

SET NOCOUNT ON


--Purge the data for the load
DELETE 	DataOutPtekC02MetLifeSubscriber
WHERE 	mapJobsID = @intJobsID

DELETE 	DataOutPtekC02MetLifeDependent
WHERE 	mapJobsID = @intJobsID

/************************************************************
		Insert new PERSON Data for DataOutPtekC02MetLifeSubscriber
************************************************************/
INSERT 	INTO [DataOutPtekC02MetLifeSubscriber] 
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[EmployeeNumber],
		[MemberSocialSecurityNumber],
		[MemberLastName],
		[MemberFirstName],
		[MemberMiddleInitial],
		[MemberDateOfBirth],
		[MemberMaritalStatus],
		[MemberSex],
		[EmployeeEmploymentDate],
		[CareOfAddress],
		[StreetAddress],
		[City],
		[State],
		[ZipCode],
		[CoverageStartDate1],
		[CoverageStopDate1],
		[Subdivision1],
		[Branch1],
		[StatusCode1],
		[MembersCoveredCode1],
		[ProductsID],
		[ProductsEmpKey],
		[OptionsID],
		[OptionsEmpKey]
		)
		(
		SELECT 	P.mapEmployersID,
				P.mapJobsID,
				P.mapFileLoadLogID,
				P.PersonsID,
				P.[MapperID],                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				P.SSN,
				P.SSN,
				P.LastName,
				P.FirstName,
				P.MiddleName,
				CONVERT(varchar, P.DateOfBirth, 101),
				P.eeMaritalStatusID,
				P.eeGenderID,
				CONVERT(varchar, P.HireDate, 101),
				P.Address2,
				P.Address,
				P.City,
				P.State,
				P.Zip,
				CONVERT(varchar, PC.CoverageChangeDate, 101),
				CONVERT(varchar, PC.CoverageEndDate, 101),
				EL.EmployerKey,                                                 -- [Subdivision1]
				EL.EmployerKey,                                                 -- [Branch1]
				P.eePersonStatusID,
				PC.eeCoverageLevelsID,
				PROD.EmployerKey,
				PROD.EmployerKey,
				OPT.EmployerKey,
				OPT.EmployerKey
		FROM 	Persons45 P 
				INNER JOIN camEmployersLocation AS EL 	ON EL.[EmployersLocationID] = P.[EmployersLocationID]
				INNER JOIN PersonCoverage45 PC ON P.PersonsID = PC.PersonsID
				INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
				INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
										AND PC.ProductsID = OPT.ProductsID
		WHERE 	PROD.EmployerKey = '1'	--This is Options 17,18,19,20,21
		AND		OPT.OptOutFlag = 0
		AND		(
					PC.CoverageEndDate IS NULL 
				OR 	PC.CoverageBeginDate <> PC.CoverageEndDate
				)
		AND 	P.mapJobsID = @intJobsID
		)
		

/************************************************************
		Insert new DEPENDENT Data for DataOutPtekC02MetLifeDependent
************************************************************/
INSERT 	INTO [DataOutPtekC02MetLifeDependent] 
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[EmployeeNumber],
		[MemberSocialSecurityNumber],
		[MemberLastName],
		[MemberFirstName],
		[MemberMiddleInitial],
		[MemberDateOfBirth],
		[MemberMaritalStatus],
		[MemberSex],
		[RelationshipCode],
		[CoverageStartDate1],
		[CoverageStopDate1],
		[Subdivision1],
		[Branch1],
		[MembersCoveredCode1],
		[DependentsID],
		[ProductsID],
		[ProductsEmpKey],
		[OptionsID],
		[OptionsEmpKey])
		(
		SELECT 	D.mapEmployersID,
				D.mapJobsID,
				P.mapFileLoadLogID,
				D.PersonsID,
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				P.SSN,
				D.SSN,
				D.LastName,
				D.FirstName,
				D.MiddleName,
				D.DateOfBirth,
				D.eeMaritalStatusID,
				D.eeGenderID,
				D.eeDependentRelationID,
				CONVERT(varchar, DC.CoverageChangeDate, 101),
				CONVERT(varchar, DC.CoverageEndDate, 101),
				EL.EmployerKey,                                                 -- [Subdivision1]
				EL.EmployerKey,                                                 -- [Branch1]
				PC.eeCoverageLevelsID,
				D.DependentsID,
				PROD.EmployerKey,
				PROD.EmployerKey,
				OPT.EmployerKey,
				Opt.EmployerKey
		FROM 	Persons45 P 
				INNER JOIN camEmployersLocation AS EL 	ON 	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
				INNER JOIN PersonCoverage45 PC 			ON 	P.mapJobsID 				= 	PC.mapJobsID
														AND	P.PersonsID 				= 	PC.PersonsID
														AND	PC.[eeCoverageLevelsID]		!=	1
				INNER JOIN Dependents45 D 				ON 	D.mapJobsID 				= 	P.mapJobsID
														AND	D.PersonsID 				= 	P.PersonsID
				INNER JOIN DependentCoverage45 DC 		ON 	DC.mapJobsID 				= 	D.mapJobsID
														AND	D.DependentsID 				= 	DC.DependentsID 
														AND PC.PersonsCoverageID 		= 	DC.PersonsCoverageID
				INNER JOIN camProducts PROD 			ON 	PC.ProductsID 				= 	PROD.ProductsID
				INNER JOIN camOptions OPT 				ON 	PC.OptionsID 				= 	OPT.OptionsID
														AND PC.ProductsID 				= 	OPT.ProductsID
		WHERE 	PROD.EmployerKey = '1'	--This is Options 17,18,19,20,21
		AND		OPT.OptOutFlag = 0
		AND 	D.IsBeneficiary != 4
		AND 	P.mapJobsID = @intJobsID
		)


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

