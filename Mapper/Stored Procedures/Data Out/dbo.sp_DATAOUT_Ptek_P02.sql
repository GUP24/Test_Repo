SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_Ptek_P02    Script Date: 4/5/2002 10:25:34 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_Ptek_P02]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_Ptek_P02]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUT_Ptek_P02] (		@intEmployersID int,
						@intJobsID as int)
AS

SET NOCOUNT ON

--Purge the data for the load
DELETE 	DATAOutADP
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

/************************************************************
--Insert new COVERAGE Data for DataOutADP
************************************************************/
INSERT INTO [DataOutADP] (
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[PersonsID],
	[CompanyCode],
	[FileNo],
	[DeductionCode],
	[DeductionAmount],
	[ProductsID],
	[OptionsID],
	[eeCoverageLevelsID],
	[CoverageBeginDate],
	[CoverageChangeDate],
	[CoverageEndDate],
	[FirstName],
	[LastName],
	[SSN])
	(SELECT P.mapEmployersID,
		P.mapJobsID,
		P.mapFileLoadLogID,
		P.PersonsID,
		P.EmployersLocationID,
		P.EmployerKey,
		PC.OptionsID,
		PC.PayPeriodCost,
		PROD.EmployerKey,
		OPT.EmployerKey,
		PC.eeCoverageLevelsID,
		PC.CoverageBeginDate,
		PC.CoverageChangeDate,
		PC.CoverageEndDate,
		P.FirstName,
		P.LastName,
		P.SSN
	FROM 	Persons P 
			INNER JOIN PersonCoverage PC ON P.PersonsID = PC.PersonsID
			INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
			INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
	WHERE 	P.mapEmployersID = @intEmployersID
	AND 	P.mapJobsID = @intJobsID
	AND		PC.mapJobsID = @intJobsID)
		



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

