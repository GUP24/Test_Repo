SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUTCeridianCOBRA    Script Date: 4/5/2002 10:25:34 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUTCeridianCOBRA]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUTCeridianCOBRA]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUTCeridianCOBRA] (	@intEmployersID int,
						@intJobsID as int)
AS

/******************************************************************
Purpose :   This Proc will Extract the COBRA Information and
			put it into the Client COBRA Tables

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards	

History:	Christopher Richards	6/3/2002

			Added more strict joins to the DependentCoverage Table
			To make sure that the Records happenend with the same 
			Event and EventDate as the Person Event

			Hung Bui				01/23/2003
			CAST P.TerminationDate to datetime for comparision instead of using string compare

			Thuy Bui				01/29/2004
									Modified
									Need to cast date as datetime for comparision
									Otherwise you will get unwanted result
									
			Jason Carden			05/13/2005
									Added field MedPlanName for Participant ONLY
									
			Richard W Collins		01/10/2007
									Added Medical Options for 2007 in Where Clauses

Notes:		
				
*******************************************************************/

DECLARE @varTableName 	varchar(30) 
DECLARE @varSQL 	varchar(1000)
DECLARE @intCvgCntr 	int
DECLARE @varCvgName 	varchar(30) 


/*
	DECLARE @intEmployersID int
	DECLARE	@intJobsID as int
	
	SET @intEmployersID = 1
	SET @intJobsID = 10
*/

SET NOCOUNT ON
SELECT @intCvgCntr = 1

--Purge the data for the load
DELETE 	DataOutPtekCeridianCOBRAParticipant
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutPtekCeridianCOBRADependent
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutPtekCeridianCOBRAHeader
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutPtekCeridianCOBRATrailer
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

/************************************************************
--Insert new PERSON Data for DataOutPtekCeridianCOBRAParticipant
************************************************************/
INSERT INTO DataOutPtekCeridianCOBRAParticipant
	([mapEmployersID],
	 [mapJobsID],
	 [mapFileLoadLogID],
	 [PersonsID],
	 [RecordSource],
	 [DivCode],
	 [UnitCode],
	 [LName],
	 [FName],
	 [MI],
	 [Street1],
	 [Street2],
	 [City],
	 [State],
	 [Zip],
	 [Phone],
	 [Gender],
	 [SSN],
	 [DOB],
	 [ESSN],
	 [Relt],
	 [Marital],
	 [QECode],
	 [QEDate],
	 [BenTermDt],
	 [EmplNum],
	 [HireDate],
	 [MedCar],
	 [MedFamStat],
	 [DentFamStat],
	 [MedPlanName],
	 [WaitBeginDt],
	 [MedCovDt],
	 [TableRecordID])
	(SELECT P.mapEmployersID,
		P.mapJobsID,
		P.mapFileLoadLogID,
		P.PersonsID,
		'P',
		EL.EmployerKey,
		EL.EmployerKey,                                                     -- [UnitCode]
		P.LastName,
		P.FirstName,
		P.MiddleName,
		P.Address,
		P.Address2,
		P.City,
		P.State,
		P.Zip,
		P.HomePhone,
		P.eeGenderID,
		P.SSN,
		CONVERT(varchar(20),P.DateOfBirth,101),
		P.SSN,
		-1,
		P.eeMaritalStatusID,
		PDCC.eeEventsID,
		CONVERT(varchar(20),ISNULL(P.TerminationDate, 
					ISNULL(P.DeathDate, 
					ISNULL(P.RetirementDate,
					ISNULL(P.ClassDate,NULL)))),101),
		CONVERT(varchar(20),PDCC.CoverageEndDate,101),
		P.EmployerKey,
		CONVERT(varchar(20),P.HireDate,101),
		OPT.EmployerKey,
		PDCC.eeCoverageLevelsID,
		PDCC.eeCoverageLevelsID,
		'Cigna Health Plan',  --Medical Plan Name
		CONVERT(varchar(20),P.HireDate,101),
		CONVERT(varchar(20),PERCOV.CoverageBeginDate,101),
		PDCC.TableRecordID
	
	FROM 	Persons40 P 
			INNER JOIN PersonDependentCobraCoverage40  PDCC ON P.PersonsID = PDCC.PersonsID
			INNER JOIN PersonCoverage40 PERCOV ON P.PersonsID = PERCOV.PersonsID
											AND PDCC.PersonsID = PERCOV.PersonsID
											AND	PDCC.ProductsID = PERCOV.ProductsID
											AND	PDCC.OptionsID = PERCOV.OptionsID
			INNER JOIN camProducts PROD ON PDCC.ProductsID = PROD.ProductsID
			INNER JOIN camOptions OPT ON PDCC.OptionsID = OPT.OptionsID
									AND PDCC.ProductsID = OPT.ProductsID
			INNER JOIN camEmployersLocation EL ON P.EmployersLocationID = EL.EmployersLocationID
	WHERE 	OPT.EmployerKey IN ('17','18','19','20', '22', '23')	--This is Medical
	AND		PDCC.DependentsID IS NULL					--Make sure this is only a Persons Record
	-- AND 	(P.TerminationDate >= '5/1/2000' OR P.TerminationDate IS NULL)
	AND 	(
				CAST(ISNULL(P.TerminationDate, '') AS datetime) >= CAST('5/1/2000' AS datetime) OR 
				P.TerminationDate IS NULL
			)
	AND		PERCOV.CoverageBeginDate <> PDCC.CoverageEndDate
	AND 	P.mapEmployersID = @intEmployersID
	AND 	P.mapJobsID = @intJobsID
	AND		PDCC.mapJobsID = @intJobsID)
		

/************************************************************
--Insert new DEPENDENT Data for DataOutPtekCeridianCOBRAParticipant
************************************************************/
INSERT INTO DataOutPtekCeridianCOBRAParticipant
	([mapEmployersID],
	 [mapJobsID],
	 [mapFileLoadLogID],
	 [PersonsID],
	 [DependentsID],
	 [RecordSource],
	 [DivCode],
	 [UnitCode],
	 [LName],
	 [FName],
	 [MI],
	 [Street1],
	 [Street2],
	 [City],
	 [State],
	 [Zip],
	 [Phone],
	 [Gender],
	 [SSN],
	 [DOB],
	 [ESSN],
	 [Relt],
	 [Marital],
	 [QECode],
	 [QEDate],
	 [BenTermDt],
	 [EmplNum],
	 [HireDate],
	 [MedCar],
	 [MedFamStat],
	 [DentFamStat],
	 [MedPlanName],
	 [WaitBeginDt],
	 [MedCovDt],
	 [PersonFirstName],
	 [PersonLastName],
	 [TableRecordID])
	(SELECT D.mapEmployersID,
		D.mapJobsID,
		P.mapFileLoadLogID,
		D.PersonsID,
		D.DependentsID,
		'D',
		EL.EmployerKey,
		EL.EmployerKey,                                                     -- [UnitCode]
		D.LastName,
		D.FirstName,
		D.MiddleName,
		Address = CASE D.SameAddressAsPerson
				WHEN 1 THEN P.Address
				WHEN 0 THEN D.Address
			END,
		Address2 = CASE D.SameAddressAsPerson
				WHEN 1 THEN P.Address2
				WHEN 0 THEN D.Address2
			END,
		City = CASE D.SameAddressAsPerson
				WHEN 1 THEN P.City
				WHEN 0 THEN D.City
			END,
		State = CASE D.SameAddressAsPerson
				WHEN 1 THEN P.State
				WHEN 0 THEN D.State
			END,
		ZIP = CASE D.SameAddressAsPerson
				WHEN 1 THEN P.Zip
				WHEN 0 THEN D.Zip
			END,
		HomePhone = CASE D.SameAddressAsPerson
				WHEN 1 THEN P.HomePhone
				WHEN 0 THEN D.HomePhone
			END,
		D.eeGenderID,
		D.SSN,
		CONVERT(varchar(20),D.DateOfBirth,101),
		P.SSN,
		D.eeDependentRelationID,
		P.eeMaritalStatusID,
		PDCC.eeEventsID,
		CONVERT(varchar(20),PDCC.CoverageEndDate,101),
		CONVERT(varchar(20),PDCC.CoverageEndDate,101),
		P.EmployerKey,	--This is the Employer Key for the Person
		CONVERT(varchar(20),P.HireDate,101),
		OPT.EmployerKey,
		'1',		--PDCC.eeCoverageLevelsID,
		'1',		--PDCC.eeCoverageLevelsID,
		'Cigna Health Plan',  --Medical Plan Name
		CONVERT(varchar(20),DC.CoverageBeginDate,101),
		CONVERT(varchar(20),DC.CoverageBeginDate,101),
		P.FirstName,
		P.LastName,
		PDCC.TableRecordID
	FROM 	Persons40 P 
		INNER JOIN Dependents40	D	ON P.PersonsID = D.PersonsID
		INNER JOIN PersonDependentCobraCoverage40  PDCC ON P.PersonsID = PDCC.PersonsID
													AND	PDCC.DependentsID = D.DependentsID
		INNER JOIN PersonCoverage40 PERCOV ON P.PersonsID = PERCOV.PersonsID
										AND PDCC.PersonsID = PERCOV.PersonsID
										AND	PDCC.ProductsID = PERCOV.ProductsID
										-- TNB 20040129 CODECHANGE
										-- AND	PDCC.OptionsID = PERCOV.OptionsID
		INNER JOIN DependentCoverage40 DC ON D.DependentsID = DC.DependentsID
										AND PERCOV.PersonsCoverageID = DC.PersonsCoverageID
		INNER JOIN camProducts PROD ON PDCC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT ON PDCC.OptionsID = OPT.OptionsID
					AND PDCC.ProductsID = OPT.ProductsID
		INNER JOIN camEmployersLocation EL ON P.EmployersLocationID = EL.EmployersLocationID
	WHERE 	OPT.EmployerKey IN ('17','18','19','20', '22', '23')	--This is Medical
	AND		P.PersonsID NOT IN	--This will exclude people with the Person (by themselfs) in the Table
					(
					SELECT	PersonsID
					FROM	PersonDependentCobraCoverage40
					WHERE	PersonsID = P.PersonsID
					AND		DependentsID IS NULL		
					)
	--AND 	P.CobraFlag <> 1
	-- AND 	(P.TerminationDate >= '5/1/2000' OR P.TerminationDate IS NULL)
	AND 	(
				CAST(ISNULL(P.TerminationDate, '') AS datetime) >= CAST('5/1/2000' AS datetime) OR 
				P.TerminationDate IS NULL
			)
	-- TNB 20040129 CODECHANGE
--	AND 	PDCC.CoverageEndDate >= '5/1/2001'
	AND 	(CAST(PDCC.[CoverageEndDate] AS datetime) >= CAST('5/1/2001' AS datetime))
	AND 	DC.CoverageBeginDate <> PDCC.CoverageEndDate
	AND 	D.mapEmployersID = @intEmployersID
	AND		D.mapJobsID = @intJobsID
	AND 	P.mapJobsID = @intJobsID
	AND		PDCC.mapJobsID = @intJobsID
	AND 	DC.mapJobsID = @intJobsID)
	



/************************************************************
--Insert new DEPENDENT Data for DataOutPtekCeridianCOBRADependent
************************************************************/
INSERT INTO DataOutPtekCeridianCOBRADependent
		([mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[PersonsID],
		[DependentsID],
		[PartSSN],
		[SSN],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[ST],
		[Zip],
		[Relt],
		[Gender],
		[DOB],
		[WaitBeginDt],
		[MedCovDt],
	 	[TableRecordID])
	(SELECT D.mapEmployersID,
		D.mapJobsID,
		P.mapFileLoadLogID,
		D.PersonsID,
		D.DependentsID,
		P.SSN,
		D.SSN,
		D.LastName,
		D.FirstName,
		D.MiddleName,
		Address = CASE D.SameAddressAsPerson
				WHEN 1 THEN P.Address
				WHEN 0 THEN D.Address
			END,
		Address2 = CASE D.SameAddressAsPerson
				WHEN 1 THEN P.Address2
				WHEN 0 THEN D.Address2
			END,
		City = CASE D.SameAddressAsPerson
				WHEN 1 THEN P.City
				WHEN 0 THEN D.City
			END,
		State = CASE D.SameAddressAsPerson
				WHEN 1 THEN P.State
				WHEN 0 THEN D.State
			END,
		ZIP = CASE D.SameAddressAsPerson
				WHEN 1 THEN P.Zip
				WHEN 0 THEN D.Zip
			END,
		D.eeDependentRelationID,
		D.eeGenderID,
		CONVERT(varchar(20),D.DateOfBirth,101),
		CONVERT(varchar(20),DC.CoverageBeginDate,101),
		CONVERT(varchar(20),DC.CoverageBeginDate,101),
		PDCC.TableRecordID
	FROM Persons40 P 
		INNER JOIN Dependents40 D ON P.PersonsID = D.PersonsID
		INNER JOIN PersonDependentCobraCoverage40  PDCC ON P.PersonsID = PDCC.PersonsID
													AND D.DependentsID = PDCC.DependentsID
		INNER JOIN PersonCoverage40 PERCOV ON P.PersonsID = PERCOV.PersonsID
											AND PDCC.PersonsID = PERCOV.PersonsID
											AND	PDCC.ProductsID = PERCOV.ProductsID
											-- TNB 20040129 CODECHANGE
											-- AND	PDCC.OptionsID = PERCOV.OptionsID
		INNER JOIN DependentCoverage40 DC ON D.DependentsID = DC.DependentsID 
											AND PERCOV.PersonsCoverageID = DC.PersonsCoverageID
											AND	PDCC.eeEventsID = DC.eeEventID	--CCR Added More Join to force strict on same event
											AND	PDCC.EventDate = DC.EventDate
		INNER JOIN camProducts PROD ON PDCC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT ON PDCC.OptionsID = OPT.OptionsID
								AND PDCC.ProductsID = OPT.ProductsID
	WHERE 	DC.CoverageBeginDate <> PDCC.CoverageEndDate
	AND	 	OPT.EmployerKey IN ('17','18','19','20', '22', '23')	--This is Medical
	-- AND 	(P.TerminationDate >= '5/1/2000' OR P.TerminationDate IS NULL)
	AND 	(
				CAST(ISNULL(P.TerminationDate, '') AS datetime) >= CAST('5/1/2000' AS datetime) OR 
				P.TerminationDate IS NULL
			)
	AND		D.PersonsID IN
					(
					SELECT	PersonsID
					FROM	PersonDependentCobraCoverage40
					WHERE	PersonsID = P.PersonsID
					AND		DependentsID IS NULL
					)
	AND 	D.mapJobsID = @intJobsID
	AND 	P.mapJobsID = @intJobsID
	AND		PERCOV.mapJobsID = @intJobsID
	AND 	DC.mapJobsID = @intJobsID
	AND		PDCC.mapJobsID = @intJobsID)


/************************************************************
--Insert new DEPENDENT Data for DataOutPtekCeridianCOBRADependent Where the Employee has Term'd
	--There will only be a record in the table for the Employee - Not the Dep
************************************************************/
INSERT INTO DataOutPtekCeridianCOBRADependent
		([mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[PersonsID],
		[DependentsID],
		[PartSSN],
		[SSN],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[ST],
		[Zip],
		[Relt],
		[Gender],
		[DOB],
		[WaitBeginDt],
		[MedCovDt],
	 	[TableRecordID])
	(SELECT D.mapEmployersID,
		D.mapJobsID,
		P.mapFileLoadLogID,
		D.PersonsID,
		D.DependentsID,
		P.SSN,
		D.SSN,
		D.LastName,
		D.FirstName,
		D.MiddleName,
		Address = CASE D.SameAddressAsPerson
				WHEN 1 THEN P.Address
				WHEN 0 THEN D.Address
			END,
		Address2 = CASE D.SameAddressAsPerson
				WHEN 1 THEN P.Address2
				WHEN 0 THEN D.Address2
			END,
		City = CASE D.SameAddressAsPerson
				WHEN 1 THEN P.City
				WHEN 0 THEN D.City
			END,
		State = CASE D.SameAddressAsPerson
				WHEN 1 THEN P.State
				WHEN 0 THEN D.State
			END,
		ZIP = CASE D.SameAddressAsPerson
				WHEN 1 THEN P.Zip
				WHEN 0 THEN D.Zip
			END,
		D.eeDependentRelationID,
		D.eeGenderID,
		CONVERT(varchar(20),D.DateOfBirth,101),
		CONVERT(varchar(20),DC.CoverageBeginDate,101),
		CONVERT(varchar(20),DC.CoverageBeginDate,101),
		PDCC.TableRecordID
	FROM Persons40 P 
		INNER JOIN Dependents40 D ON P.PersonsID = D.PersonsID
		INNER JOIN PersonDependentCobraCoverage40  PDCC ON P.PersonsID = PDCC.PersonsID
		INNER JOIN PersonCoverage40 PERCOV ON P.PersonsID = PERCOV.PersonsID
											AND PDCC.PersonsID = PERCOV.PersonsID
											AND	PDCC.ProductsID = PERCOV.ProductsID
											-- TNB 20040129 CODECHANGE
											-- AND	PDCC.OptionsID = PERCOV.OptionsID
		INNER JOIN DependentCoverage40 DC ON D.DependentsID = DC.DependentsID 
											AND PERCOV.PersonsCoverageID = DC.PersonsCoverageID
											AND	PDCC.eeEventsID = DC.eeEventID	--CCR Added More Join to force strict on same event
											AND	PDCC.EventDate = DC.EventDate
		INNER JOIN camProducts PROD ON PDCC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT ON PDCC.OptionsID = OPT.OptionsID
								AND PDCC.ProductsID = OPT.ProductsID
	WHERE 	DC.CoverageBeginDate <> PDCC.CoverageEndDate
	AND 	OPT.EmployerKey IN ('17','18','19','20', '22', '23')	--This is Medical
	AND		P.TerminationDate IS NOT NULL
	-- AND 	P.TerminationDate >= '5/1/2000'
	AND 	(
			CAST(ISNULL(P.TerminationDate, '') AS datetime) >= CAST('5/1/2000' AS datetime)
			)
	AND		D.DependentsID NOT IN 
					(
					SELECT	DependentsID
					FROM	DataOutPtekCeridianCOBRADependent
					WHERE	mapJobsID = @intJobsID
					AND		DependentsID IS NOT NULL
					)
	AND		D.DependentsID NOT IN
					(
					SELECT	DependentsID
					FROM	PersonDependentCobraCoverage40
					WHERE	PersonsID = D.PersonsID
					AND		DependentsID IS NOT NULL
					)
	AND 	D.mapJobsID = @intJobsID
	AND 	P.mapJobsID = @intJobsID
	AND		PERCOV.mapJobsID = @intJobsID
	AND 	DC.mapJobsID = @intJobsID
	AND		PDCC.mapJobsID = @intJobsID)



/***********************************************************************
Get the FSA Amount
--WE need to supply the FSA amount for COBRA People
***********************************************************************/

UPDATE DO
SET DO.FSAAmount = PC.MonthlyCost
FROM DataOutPtekCeridianCOBRAParticipant DO 
	INNER JOIN PersonCoverage40 PC ON DO.PersonsID = PC.PersonsID
	INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
	INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
				AND PC.ProductsID = OPT.ProductsID
WHERE OPT.EmployerKey = '24'


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

