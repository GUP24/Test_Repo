SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_RejectedCoverage]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_RejectedCoverage]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_RejectedCoverage
AUTHOR:		
DATE CREATED:	
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
06/07/02	Subhash		Procedure Encrypted
07/01/2002	Srikanth	Removed Temp table
********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_RejectedCoverage]
(
	@AdminID 	INT, 
	@EmployersID 	INT, 
	@ProductsID 	INT, 
	@sortBy 	VARCHAR(100)
)
AS
SET NOCOUNT ON

DECLARE @strSQL		VARCHAR(4000),
	@strSQL1	VARCHAR(50),
	@strSQL2	VARCHAR(50),
	@strSQL3	VARCHAR(50),
	@strSQL4	VARCHAR(100),
	@strSQL5	VARCHAR(1500),
	@strSQL6	VARCHAR(1500)

SELECT  @strSQL1 = ''
SELECT  @strSQL2 = ''
SELECT  @strSQL3 = ''

IF @ProductsID <> 0 
BEGIN
	SELECT  @strSQL1 = " AND RAPC.ProductsID = " + STR(@ProductsID)
	SELECT  @strSQL2  = " AND RPPC.ProductsID = " + STR(@ProductsID)
END

IF LEN(@sortBy) > 0  
	SELECT @strSQL3 = " ORDER BY "  + @sortBy

SELECT @strSQL4 = " AND EmpLocationAdmin.AdministrationID = " + STR(@AdminID)

SELECT @strSQL5 = " SELECT DISTINCT Persons.FirstName, " +
		  " Persons.MiddleName, " +
		  " Persons.LastName, " +
		  " persons.ssn, " +
		  " Products.ProductName, " +
		  " Options.OptionName, " +
		  " OptionsCoverageLevels.CoverageName, " +
		  " RAPC.Volume, " +
	    	  " RAPC.eeApprovalFlagID, " +
		  " RAPC.RejectionReason, " +
		  " RAPC.AppPersonRecordID, " +
	  	  " RAPC.PersonsCoverageID, " +
		  " 0 As TableID, " +
		  " Products.eeProductTypeID, " +
		  " 0 As CYNYFlag " +
		  " FROM RejectedAppPersonCoverage RAPC " +
		  " INNER JOIN Persons ON RAPC.PersonsID = Persons.PersonsID " +
		  " INNER JOIN Products ON RAPC.ProductsID = Products.ProductsID " +
		  " AND RAPC.EmployersID = Products.EmployersID " +
		  " INNER JOIN Options ON RAPC.OptionsID = Options.OptionsID " +
		  " AND RAPC.EmployersID = Options.EmployersID " +
		  " INNER JOIN EmpLocationAdmin ON Persons.EmployersLocationID = EmpLocationAdmin.EmployersLocationID " +
		  " LEFT OUTER JOIN OptionsCoverageLevels ON RAPC.OptionsID = OptionsCoverageLevels.OptionsID " +
		  " AND RAPC.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID " +
		  " AND RAPC.EmployersID = OptionsCoverageLevels.EmployersID " +
		  " WHERE (RAPC.eeApprovalFlagID = 4) " +
		  " AND RAPC.EmployersID = "


SELECT @strSQL6 = " UNION SELECT DISTINCT Persons.FirstName, " +
		  " Persons.MiddleName, " +
		  " Persons.LastName, " +
		  " Persons.ssn, " +
		  " Products.ProductName, " +
		  " Options.OptionName, " +
		  " OptionsCoverageLevels.CoverageName, " +
		  " RPPC.Volume, " +
		  " RPPC.eeApprovalFlagID, " +
		  " RPPC.RejectionReason, " +
		  " RPPC.PendingPersRecordID, " +
		  " RPPC.PersonsCoverageID , " + 
		  " 1 As TableID, " +
		  " Products.eeProductTypeID, " +
		  " 0 As CYNYFlag " +
		  " FROM RejectedPendingPersCoverage RPPC " +
		  " INNER JOIN Persons ON RPPC.PersonsID = Persons.PersonsID " +
		  " INNER JOIN Products ON RPPC.ProductsID = Products.ProductsID " +
		  " AND RPPC.EmployersID = Products.EmployersID " +
		  " INNER JOIN Options ON RPPC.OptionsID = Options.OptionsID " +
		  " AND RPPC.EmployersID = Options.EmployersID " +
		  " INNER JOIN EmpLocationAdmin ON Persons.EmployersLocationID = EmpLocationAdmin.EmployersLocationID " +
		  " LEFT OUTER JOIN OptionsCoverageLevels ON RPPC.OptionsID = OptionsCoverageLevels.OptionsID " +
		  " AND RPPC.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID " +
		  " AND RPPC.EmployersID = OptionsCoverageLevels.EmployersID " +
		  " WHERE RPPC.eeApprovalFlagID =  4 " +
		  " AND RPPC.EmployersID = "

SELECT @strSQL = @strSQL5 + STR(@EmployersID) + @strSQL4 + @strSQL1 + @strSQL6 + STR(@EmployersID) + @strSQL4 + @strSQL2 + @strSQL3
EXEC (@strSQL)

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


