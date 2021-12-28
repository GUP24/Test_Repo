SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_EOIPendReqByProduct]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_EOIPendReqByProduct]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_EOIPendReqByProduct
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	Will return all the pending request for all the person managed by supplied admin.
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_EOIPendReqByProduct]
(
	@intAdminID	INT,
	@intProductsID	INT,
	@strOrderBY	VARCHAR(30)
)
WITH ENCRYPTION
AS
DECLARE @strSQL		VARCHAR(3000)
DECLARE @strSQL1	VARCHAR(100)
DECLARE @strSQL2	VARCHAR(2000)
DECLARE @strSQL3	VARCHAR(1000)
DECLARE @strSQL4	VARCHAR(100)

SELECT @strSQL1 = ''

If @intProductsID <> 0
        SELECT @strSQL1 = " and PendingPersCoverage.ProductsID = " + STR(@intProductsID)
SELECT @strSQL2 = " SELECT DISTINCT " +
		  " Persons.FirstName, " +
	 	  " Persons.MiddleName, " +
		  " Persons.LastName, " +
		  " Products.ProductName, " +
		  " Persons.SSN, " +
		  " PendingPersCoverage.PersonsCoverageID, " +
		  " PendingPersCoverage.Volume, " +
		  " Products.ShowVolumeFlag, " +
		  " PendingPersCoverage.CoverageBeginDate, " +
		  " eeEvents.EventName, " +
		  " PendingPersCoverage.eeApprovalFlagID, " +
		  " PendingPersCoverage.RejectionReason, " +
		  " Options.OptionName, " +
		  " OptionsCoverageLevels.CoverageName, " +
		  " PendingPersCoverage.ProcessFlag, " +
		  " PendingPersCoverage.PendingPersRecordID " +
		  " FROM PendingPersCoverage " +
		  " INNER JOIN Persons ON PendingPersCoverage.PersonsID = Persons.PersonsID " +
		  " INNER JOIN Products ON PendingPersCoverage.ProductsID = Products.ProductsID " +
		  " INNER JOIN EmpLocationAdmin ON Persons.EmployersLocationID = EmpLocationAdmin.EmployersLocationID " +
		  " INNER JOIN Options ON PendingPersCoverage.OptionsID = Options.OptionsID " +
		  " INNER JOIN eeEvents ON PendingPersCoverage.eeEventID = eeEvents.eeEventsID " +
		  " LEFT OUTER JOIN OptionsCoverageLevels ON Options.OptionsID = OptionsCoverageLevels.OptionsID " +
		  " AND PendingPersCoverage.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID " +
		  " WHERE EmpLocationAdmin.AdministrationID = " 

SELECT @strSQL3 = " AND (PendingPersCoverage.CoverageEndDate IS NULL " +
		  " OR (DateDiff(d,getDate(),PendingPersCoverage.CoverageEndDate) > 0  " +
		  " AND DateDiff(d,PendingPersCoverage.CoverageChangeDate,PendingPersCoverage.CoverageEndDate) <> 0)) " +
		  " AND PendingPersCoverage.ProofDocument IS NOT NULL " +
		  " AND PendingPersCoverage.eeApprovalflagID = 2 " 

SELECT @strSQL4 = ''

IF LEN(@strOrderBY) > 1
	SELECT @strSQL4 = " Order By " +  @strOrderBY

SELECT @strSQL = @strSQL2 + STR(@intAdminID) + @strSQL3 + @strSQL1 + @strSQL4

EXEC (@strSQL)

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_EOIPendReqByProduct]  TO [eeCampus]
GO