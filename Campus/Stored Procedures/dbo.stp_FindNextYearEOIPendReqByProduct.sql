if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_FindNextYearEOIPendReqByProduct]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_FindNextYearEOIPendReqByProduct]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		Pending Request for employee, Called by Administrator
CAMPUS VERSION: 4.5
DATE CREATED:	07/01/2002
AUTHOR: 	Tamara
DESCRIPTION	Will return all pending request from next year based on person admin and 
		Products.
MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
05/04/2004	yogesh			need to display level information for ptype = 11
08/14/2008	Subhash				Added search by fields QC# 7756
********************************************************************************/

CREATE PROCEDURE dbo.stp_FindNextYearEOIPendReqByProduct 			 
(
	@EmployersID int,
	@AdminID int,
	@ProductsID int,
	@OrderBY varChar(50),
	@LastName varchar(50),
	@FirstName varchar(50),
	@LocationID int
)

AS
Declare  @StrSQL VarChar(3000)

set @StrSQL = ""
set @StrSQL = "SELECT DISTINCT Persons.PersonsID,Persons.FirstName, Persons.MiddleName, Persons.LastName, " +
"NextYearProducts.ProductName, Persons.SSN, NextYearPendingPersCoverage.PersonsCoverageID, " +
"NextYearPendingPersCoverage.Volume, NextYearProducts.ShowVolumeFlag, NextYearProducts.ProductPlanEndDate, " +
"NextYearPendingPersCoverage.CoverageBeginDate, NextYearPendingPersCoverage.CoverageChangeDate, EmployersEvents.EmployersEventName As EventName," +
"NextYearPendingPersCoverage.eeApprovalFlagID, NextYearPendingPersCoverage.RejectionReason, " +
"NextYearOptions.OptionName, NextYearOptionsCvgLevels.CoverageName, 1 as ProofRequired, NextYearProducts.eeProductTypeID,NextYearPendingPersCoverage.ProductsID, " +
"NextYearPendingPersCoverage.eeElectionTypeID " +
"FROM NextYearPendingPersCoverage INNER JOIN " +
"Persons ON NextYearPendingPersCoverage.PersonsID = Persons.PersonsID INNER JOIN " +
"NextYearProducts ON NextYearPendingPersCoverage.ProductsID = NextYearProducts.ProductsID INNER JOIN " +
"EmpLocationAdmin ON Persons.EmployersLocationID = EmpLocationAdmin.EmployersLocationID INNER JOIN " +
"EmployersEvents ON Persons.EmployersID = EmployersEvents.EmployersID " + 
"and NextYearPendingPersCoverage.eeEventID = EmployersEvents.eeEventsID INNER JOIN " +
"NextYearOptions ON NextYearPendingPersCoverage.OptionsID = NextYearOptions.OptionsID LEFT OUTER " +
"JOIN NextYearOptionsCvgLevels ON NextYearOptions.OptionsID = NextYearOptionsCvgLevels.OptionsID AND " +
"NextYearPendingPersCoverage.eeCoverageLevelsID = NextYearOptionsCvgLevels.eeCoverageLevelsID " +
" Where EmpLocationAdmin.AdministrationID = " + Str(@AdminID) +
" and EmpLocationAdmin.EmployersID = " + Str(@EmployersID) +
" and (NextYearPendingPersCoverage.CoverageEndDate is Null " +
" or (DateDiff(d,getDate(),NextYearPendingPersCoverage.CoverageEndDate) > 0   " +
" and DateDiff(d,NextYearPendingPersCoverage.CoverageChangeDate,NextYearPendingPersCoverage.CoverageEndDate) <> 0)) " +
" and NextYearPendingPersCoverage.eeApprovalflagID = 2 "
If Not (@ProductsID = 0) 
	set  @StrSQL = @StrSQL + " and NextYearPendingPersCoverage.ProductsID = " + Str(@ProductsID) + ""
If Len(@LastName) > 0 
	set  @StrSQL = @StrSQL + " and Persons.LastName like '" + ltrim(@LastName) + "%'"
If Len(@FirstName) > 0
	set  @StrSQL = @StrSQL + " and Persons.FirstName like '" + ltrim(@FirstName) + "%'"
If Not (@LocationID = 0) 
	set  @StrSQL = @StrSQL + " and Persons.EmployersLocationID = " + Str(@LocationID) + ""
If Len(@OrderBy) > 1 
	set @StrSQL = @StrSQL + " Order By " + @OrderBy
exec (@StrSQL)

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
