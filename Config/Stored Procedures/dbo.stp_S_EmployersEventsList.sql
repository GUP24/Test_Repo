SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_EmployersEventsList    Script Date: 6/5/2002 2:49:23 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_EmployersEventsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_EmployersEventsList]
GO
/****** Object:  Stored Procedure dbo.stp_S_EmployersEventsList    Script Date: 05/01/2002 3:08:18 PM ******/
Create Procedure dbo.stp_S_EmployersEventsList
	@EmployersID int,
	@CNFServerInfoID int

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/21/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of Events defined for the Employer

	Modification Date	: 1/29/2008
	Modified By		: Subhash
	Description		: JSL Enhancements: Support for Future Event Dates
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(700)

BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	Set @cmd = 'Select ee.EmployersID,ee.eeEventsID,ee.EmployersEventName,eee.EventName,ee.NavigationBarLabel,
			eee.NavigationBarLabel as SysNavigationBarLabel,eee.MandatoryFlag, eee.SupportFutureDatesFlag, e.FutureEventsFlag, ee.NumberOfDaysInFuture 
			from '+ltrim(@CampDBName)+'.dbo.EmployersEvents ee 
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeEvents eee ON eee.eeEventsID = ee.eeEventsID 
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.Employers e ON e.EmployersID = ee.EmployersID
			Where ee.EmployersID = '+ltrim(@EmployersID)+' Order By ee.EmployersEventName '
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

