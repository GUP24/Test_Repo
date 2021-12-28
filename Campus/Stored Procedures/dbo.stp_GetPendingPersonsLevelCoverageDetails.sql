if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_GetPendingPersonsLevelCoverageDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_GetPendingPersonsLevelCoverageDetails]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
go

-----------------------------------------------------------
-- Type: Stored Procedure
-- Name: stp_GetPendingPersonsLevelCoverageDetails
-----------------------------------------------------------


CREATE PROCEDURE dbo.stp_GetPendingPersonsLevelCoverageDetails

@intPersonsID int,
@intProductsID int,
@intEmployersID int,
@intRecordID int,
@TableFlag int

AS

/********************************************************************************
FOR:		This Sp will return Pending Person Level Coverage Details
CAMPUS VERSION: 5.5
DATE CREATED:	02/23/2004
AUTHOR: 	Subhash

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
09/14/2004	Subhash		Modified to return PersonsLevelCoverage details 
				Used in Manage Beneficieries feature

********************************************************************************/

If @TableFlag = 1
	Begin
	SELECT 	CASE OLText.LevelTypeFlag
			WHEN 0 THEN OL.LevelName 
			WHEN 2 THEN "$" + convert(varchar,APCL.LevelAmount)
			ELSE OL.LevelName
		END AS LevelName
	FROM 	PersonsLevelCoverage APCL 
		INNER JOIN OptionsLevels OL ON APCL.OptionsLevelsID = OL.OptionsLevelsID And APCL.EmployersID = OL.EmployersID 
		INNER JOIN OptionsLevelsText OLText ON OL.LevelFlag = OLText.LevelFlag And OL.EmployersID = OLText.EmployersID And OL.ProductsID =  OLText.ProductsID
	WHERE	APCL.PersonsCoverageID = @intRecordID
	ORDER BY OL.LevelFlag
	End
Else If @TableFlag = 2
	Begin
	SELECT 	CASE OLText.LevelTypeFlag
			WHEN 0 THEN OL.LevelName 
			WHEN 2 THEN "$" + convert(varchar,APCL.LevelAmount)
			ELSE OL.LevelName
		END AS LevelName
	FROM 	AppPersonsLevelCoverage APCL 
		INNER JOIN OptionsLevels OL ON APCL.OptionsLevelsID = OL.OptionsLevelsID And APCL.EmployersID = OL.EmployersID 
		INNER JOIN OptionsLevelsText OLText ON OL.LevelFlag = OLText.LevelFlag And OL.EmployersID = OLText.EmployersID And OL.ProductsID =  OLText.ProductsID
	WHERE	APCL.AppPersonCoverageID = @intRecordID
	ORDER BY OL.LevelFlag
	End
Else If @TableFlag = 3
	Begin
	SELECT 	CASE OLText.LevelTypeFlag
			WHEN 0 THEN OL.LevelName 
			WHEN 2 THEN "$" + convert(varchar,APCL.LevelAmount)
			ELSE OL.LevelName
		END AS LevelName
	FROM 	PendingPersLevelCoverage APCL 
		INNER JOIN OptionsLevels OL ON APCL.OptionsLevelsID = OL.OptionsLevelsID And APCL.EmployersID = OL.EmployersID 
		INNER JOIN OptionsLevelsText OLText ON OL.LevelFlag = OLText.LevelFlag And OL.EmployersID = OLText.EmployersID And OL.ProductsID =  OLText.ProductsID
	WHERE	APCL.PendingPersRecordID = @intRecordID
	ORDER BY OL.LevelFlag
	End
Else If @TableFlag = 4 -- NY Pending
	BEGIN
	SELECT 	CASE OLText.LevelTypeFlag
			WHEN 0 THEN OL.LevelName 
			WHEN 2 THEN "$" + convert(varchar,APCL.LevelAmount)
			ELSE OL.LevelName
		END AS LevelName
	FROM 	NextYearPendingPersLevelCoverage APCL 
		INNER JOIN NextYearOptionsLevels OL ON APCL.OptionsLevelsID = OL.OptionsLevelsID And APCL.EmployersID = OL.EmployersID 
		INNER JOIN NextYearOptionsLevelsText OLText ON OL.LevelFlag = OLText.LevelFlag And OL.EmployersID = OLText.EmployersID And OL.ProductsID =  OLText.ProductsID
	WHERE	APCL.PersonsCoverageID = @intRecordID
	ORDER BY OL.LevelFlag
	END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
