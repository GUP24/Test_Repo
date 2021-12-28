SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_NWA_P01    Script Date: 4/5/2002 10:25:32 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_NWA_P01]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_NWA_P01]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUT_NWA_P01](	@intEmployersID int,
						@intJobsID as int)
AS

SET NOCOUNT ON

--Purge the data for the load
DELETE 	DataOutNWAP01Deduction
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutNWAP01Header
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID


/************************************************************
--Insert new PERSON Data for DataOutCeridianFSASubscriber
************************************************************/
INSERT INTO [DataOutNWAP01Deduction] (
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[PersonsID],
		[PersonsCoverageID],
		[EmployeeNo],
		[SSN],
		[BiDedAmt],
		[MonthLimAmt],
		[FirstName],
		[LastName],
		[ProductsID],
		[OptionsID])
	(SELECT P.mapEmployersID,
		P.mapJobsID,
		P.mapFileLoadLogID,
		P.PersonsID,
		PC.PersonsCoverageID,
		P.EmployerKey,
		P.SSN,
		PC.PayPeriodCost,
		PC.MonthlyCost,
		P.FirstName,
		P.LastName,
		PROD.EmployerKey,
		OPT.EmployerKey
	FROM 	Persons P INNER JOIN PersonCoverage PC	ON P.PersonsID = PC.PersonsID
		INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
					AND PC.ProductsID = OPT.ProductsID
	AND 	PROD.EmployerKey in ('25','26')	-- This is the STD Product
	AND	P.TerminationDate IS NULL	-- Do not Include anyone that has Terminated
	AND	PC.CoverageEndDate IS NULL	-- Do Not Include anyone that has Termd Coverage
	AND 	P.mapEmployersID = @intEmployersID
	AND 	P.mapJobsID = @intJobsID
	AND	PC.mapJobsID = @intJobsID)
		



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

