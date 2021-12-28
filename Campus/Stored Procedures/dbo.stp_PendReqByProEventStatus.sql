SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_PendReqByProEventStatus]') 
		AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
DROP PROCEDURE [dbo].[stp_PendReqByProEventStatus]
GO
/********************************************************************************
Name 		:stp_PendReqByProEventStatus
AUTHOR		:Tamara
DATE		:06/02/2002
VERSION CREATED	:4.5
DESCRIPTION	:Will return all pending request based on product,event and Status
MODIFICATION HISTORY
DATE		NAME		DESCRIPTION
----------------------------------------------------------------------------------
10/02/2003	sdarisipudi	returned producttypeID for issue #5028
4/5/2004	yogesh		returns productsid,personsid for ptypeid = 11 processing
10/11/2005	subhash		#4868 CoverageChangeDate condition included
***********************************************************************************/
CREATE PROCEDURE [dbo].[stp_PendReqByProEventStatus]
(
	@intEmployersID		INT,
	@intAdminID		INT,	
	@intProductsID 		INT,
	@intEventID		INT,
	@intAppFlagID		INT,
	@strOrderBy		VARCHAR(50)
)

AS

--Begin Test Data
--SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
--GO
--Declare @intEmployersID INT,@intAdminID INT,@intProductsID INT,@intEventID INT,@intAppFlagID INT,@strOrderBy VARCHAR(50)
--Select @intEmployersID=1,@intAdminID=3,@intProductsID=0,@intEventID=0,@intAppFlagID=0,@strOrderBy='lastname'
--End Test Data

DECLARE	@strSQL1 VARCHAR(300)
DECLARE	@strSQL2 VARCHAR(3000)
DECLARE	@strSQL3 VARCHAR(500)
DECLARE	@strSQL4 VARCHAR(3500)
SELECT @strSQL1 = ''
IF @intProductsID <> 0
	SELECT @strSQL1 = @strSQL1 + " AND AppPersonCoverage.ProductsID = " + STR(@intProductsID)

IF @intEventID <> 0
	SELECT @strSQL1 = @strSQL1 + " AND AppPersonCoverage.eeEventID = " + STR(@intEventID)

IF @intAppFlagID <> 0
	SELECT @strSQL1 = @strSQL1 + " AND AppPersonCoverage.eeApprovalFlagID = " + STR(@intAppFlagID)
IF LEN(@strOrderBy) > 1
	begin
		If UPPER(@strOrderBy) = 'COVERAGECHANGEDATE'
			SELECT @strSQL1 = @strSQL1 + " Order By AppPersonCoverage." + @strOrderBy
		Else
			SELECT @strSQL1 = @strSQL1 + " Order By " + @strOrderBy
	end


SELECT @strSQL2 = "SELECT DISTINCT Persons.PersonsID,Persons.FirstName, Persons.MiddleName, Persons.LastName, " +
	" Products.ProductName, Persons.SSN, AppPersonCoverage.PersonsCoverageID, " +
	" AppPersonCoverage.Volume,Products.ShowVolumeFlag, EE.ProofRequired,  " +
	" AppPersonCoverage.CoverageBeginDate, AppPersonCoverage.CoverageChangeDate, " + 
	" AppPersonCoverage.ProofRequiredDate, ee.EmployersEventName as EventName, " +
	" AppPersonCoverage.eeApprovalFlagID, AppPersonCoverage.RejectionReason, " +
	" Options.OptionName, OptionsCoverageLevels.CoverageName, " +
	" AppPersonCoverage.AppPersonRecordID, Products.eeProductTypeID,AppPersonCoverage.ProductsID, " +
	" pc.PaidThroughDate, AppPersonCoverage.EventDate " +
	" FROM AppPersonCoverage " +
	" INNER JOIN Persons ON AppPersonCoverage.PersonsID = Persons.PersonsID " +
	" INNER JOIN Products ON AppPersonCoverage.ProductsID = Products.ProductsID " +
	" INNER JOIN EmpLocationAdmin ON Persons.EmployersLocationID = EmpLocationAdmin.EmployersLocationID " +
	" INNER JOIN Options ON AppPersonCoverage.OptionsID = Options.OptionsID " +
	" INNER JOIN EmployersEvents ee ON AppPersonCoverage.eeEventID = ee.eeEventsID " +
	" and AppPersonCoverage.EmployersID = ee.EmployersID " +
	" LEFT OUTER JOIN OptionsCoverageLevels ON Options.OptionsID = OptionsCoverageLevels.OptionsID " +
	" AND AppPersonCoverage.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID " +
	" LEFT OUTER JOIN (PersonCoverage pc INNER JOIN Options pco ON pc.OptionsID = pco.OptionsID) " +
	" 	ON AppPersonCoverage.PersonsCoverageID = pc.PersonsCoverageID " +
	" LEFT OUTER JOIN PremiumProcessingSchedule pps ON AppPersonCoverage.EmployersID = pps.EmployersID " +
	" WHERE EmpLocationAdmin.AdministrationID = " + STR(@intAdminID) +
	" AND EmpLocationAdmin.EmployersID = " + STR(@intEmployersID) +
	" AND (AppPersonCoverage.eeApprovalFlagID  = 2  OR (AppPersonCoverage.eeApprovalFlagID = 3 AND " +
		" (pc.Volume > AppPersonCoverage.Volume OR pco.OptionProcessOrder > Options.OptionProcessOrder) " +
		" AND pc.PaidThroughDate < pps.CurrentPaidThroughDate))" 
		


SELECT @strSQL3 = " AND (AppPersonCoverage.CoverageEndDate IS NULL " +
		" OR (DateDiff(day,getDate(),AppPersonCoverage.CoverageEndDate) > 0 " +
		" AND DateDiff(day,AppPersonCoverage.CoverageChangeDate,AppPersonCoverage.CoverageEndDate) <> 0)) " 

SELECT @strSQL4 = @strSQL2 + @strSQL3 + @strSQL1

EXEC (@strSQL4)

GO
SET QUOTED_IDENTIFIER  OFF SET ANSI_NULLS  ON 
GO

