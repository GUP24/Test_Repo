SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_PayCalendarDetails    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_PayCalendarDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_PayCalendarDetails]
GO
/****** Object:  Stored Procedure dbo.stp_S_PayCalendarDetails    Script Date: 05/01/2002 3:08:19 PM ******/
Create Procedure stp_S_PayCalendarDetails
	@PayCycleID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/4/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a List of PayCalendars defined for a PayCycle.

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(750)
Declare @TableName varchar(50)
BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	If @NYFlag = 0
		Set @TableName = 'PayCalendar'
	Else If @NYFlag = 1
		Set @TableName = 'NextYearPayCalendar'
	Else
		Set @TableName = 'PayCalendar'

	Set @cmd = 'Select pc.PayCalendarID,pc.PayCycleID,pc.PayrollSnapDate,
				pc.PayrollFeedDate,pc.PayYearDate,pc.AuditLogonID,pc.EmployerKey
			from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' pc  where pc.PayCycleID = '+ltrim(@PayCycleID)+' order by pc.PayCalendarID '
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
