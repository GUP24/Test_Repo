SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUTCeridianFSA    Script Date: 4/5/2002 10:25:34 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUTCeridianFSA]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUTCeridianFSA]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUTCeridianFSA] (	@intEmployersID int,
						@intJobsID as int)
AS

/******************************************************************
Purpose :   This Proc will Extract the Ceridian FSA Information and
			put it into the Client Ceridian FSA Tables

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards	

History:	Hung Bui				01/23/2003
			
			CAST P.TerminationDate to datetime for comparision instead of using string compare
Notes:		
				
*******************************************************************/

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID		int
	SET @intEmployersID = 1
	SET @intJobsID = 15
*/
	
SET NOCOUNT ON

--Purge the data for the load
DELETE 	DataOutCeridianFSASubscriber
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutCeridianFSATrailer
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID


/************************************************************
--Insert new PERSON Data for DataOutCeridianFSASubscriber
************************************************************/
INSERT INTO [DataOutCeridianFSASubscriber]
		([mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[PersonsID],
		[PersonsCoverageID],
		[DivisionCode],
		--[ActivePlanYear],
		[SocialSecurityNumber],
		[PlanElectionCode],
		[LastName],
		[FirstName],
		[StreetAddress],
		[AddressSuplement],
		[City],
		[State],
		[ZipCode],
		[EmployeeTerminationDate],
		[BenefitEligibilityCode],
		[InitialBenefitEffectiveDate],
		[CurrentBenefitEffectiveDate],
		[BenefitTerminationDate],
		AnnualEmployeePreTaxGoalAmount,
		ProductsID,
		OptionsID)
	(SELECT P.mapEmployersID,
			P.mapJobsID,
			P.mapFileLoadLogID,
			P.PersonsID,
			PC.PersonsCoverageID,
			EL.EmployerKey,                                                 -- [DivisionCode]
			--SUBSTRING(CONVERT(varchar,EMP.CurrentYearPlanStartDate,1),7,2),
			P.SSN,
			OPT.EmployerKey,
			P.LastName,
			P.FirstName,
			P.Address,
			P.Address2,
			P.City,
			P.State,
			P.Zip,
			CONVERT(varchar,P.TerminationDate,101),
			P.eePersonStatusID,
			CONVERT(varchar,PC.CoverageBeginDate,101),
			CONVERT(varchar,PC.CoverageChangeDate,101),
			CONVERT(varchar,PC.CoverageEndDate,101),
			PC.GoalAmount,
			PROD.EmployerKey,
			OPT.EmployerKey
	FROM 	Persons P 
			INNER JOIN camEmployersLocation AS EL 	ON EL.[EmployersLocationID] = P.[EmployersLocationID]
			INNER JOIN PersonCoverage PC ON P.PersonsID = PC.PersonsID
			INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
			INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
									AND PC.ProductsID = OPT.ProductsID
	WHERE 	OPT.EmployerKey in ('24','25')	--This is Health Care and Dependent Care Spending Account
	/*
	AND		(
				P.TerminationDate IS NULL 
			OR 	P.TerminationDate > '1/1/2001'
			)
	*/
	AND 	(
			CAST(ISNULL(P.TerminationDate, '') AS datetime) > CAST('1/1/2001' AS datetime) OR 
			P.TerminationDate IS NULL
			)
	AND 	P.mapJobsID = @intJobsID
	)
		
		
		
		


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

