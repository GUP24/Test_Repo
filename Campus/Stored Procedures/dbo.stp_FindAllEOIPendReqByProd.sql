if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_FindAllEOIPendReqByProd]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_FindAllEOIPendReqByProd]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		[Generate EOI Pending Report by product for Admin and Employer]
CAMPUS VERSION: [3.0]
DATE CREATED:	[1/1/2000]
AUTHOR: 	[Pradeep Kumar]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]
05/04/2004	yogesh			show multi level information for product
02/04/2005	Carlis		Release 6.5 Functionality for eeApprovalFlagID 3
********************************************************************************/
CREATE PROCEDURE dbo.stp_FindAllEOIPendReqByProd
(
	@EmployersID Int,
	@AdminID Int,
	@ProductsID int,
	@OrderBY varChar(50)
)


AS

Declare  @StrSQL VarChar(3000)
	set @StrSQL = ''
	set @StrSQL = "SELECT DISTINCT Persons.PersonsID,Persons.FirstName, Persons.MiddleName, Persons.LastName, " +
		"Products.ProductName, Persons.SSN, PendingPersCoverage.PersonsCoverageID, " +
		"PendingPersCoverage.Volume, Products.ShowVolumeFlag, Products.ProductPlanEndDate, " +
		"PendingPersCoverage.PendingPersRecordID, PendingPersCoverage.ProcessFlag, EE.ProofRequired, " +
		"PendingPersCoverage.CoverageBeginDate, PendingPersCoverage.CoverageChangeDate, ee.EmployersEventName as EventName, " +
		"PendingPersCoverage.eeApprovalFlagID, PendingPersCoverage.RejectionReason, " +
		"Options.OptionName, OptionsCoverageLevels.CoverageName, Products.eeProductTypeID,PendingPersCoverage.ProductsID " +
		" FROM PendingPersCoverage INNER JOIN " +
		"Persons ON PendingPersCoverage.PersonsID = Persons.PersonsID INNER JOIN " +
		"Products ON PendingPersCoverage.ProductsID = Products.ProductsID INNER JOIN " +
		"EmpLocationAdmin ON Persons.EmployersLocationID = EmpLocationAdmin.EmployersLocationID " +
		"INNER JOIN Options ON PendingPersCoverage.OptionsID = Options.OptionsID INNER JOIN " +
		"EmployersEvents ee ON PendingPersCoverage.eeEventID = ee.eeEventsID " +
		"and PendingPersCoverage.EmployersID = ee.EmployersID LEFT OUTER " +
		"JOIN OptionsCoverageLevels ON Options.OptionsID = OptionsCoverageLevels.OptionsID AND " +
		"PendingPersCoverage.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID " +
		" Where EmpLocationAdmin.AdministrationID = " + Str(@AdminID) + " " +
		" and EmpLocationAdmin.EmployersID = " + Str(@EmployersID) + " " +
		" and (PendingPersCoverage.CoverageEndDate is Null " +
		" or (DateDiff(d,getDate(),PendingPersCoverage.CoverageEndDate) > 0 " +
		" and DateDiff(d,PendingPersCoverage.CoverageChangeDate,PendingPersCoverage.CoverageEndDate) <> 0)) " +
		" and PendingPersCoverage.eeApprovalflagID IN (2,3) " 
	If Not (@ProductsID = 0) 
     	  	set @StrSQL = @StrSQL + " and PendingPersCoverage.ProductsID = " + Str(@ProductsID) + ""


	If Len(@OrderBY) > 1 
		set @StrSQL = @StrSQL + " Order By " + @OrderBY

	exec (@StrSQL)

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
