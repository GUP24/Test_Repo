SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_PayCycleDetails    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_PayCycleDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_PayCycleDetails]
GO
/****** Object:  Stored Procedure dbo.stp_S_PayCycleDetails    Script Date: 05/01/2002 3:08:19 PM ******/
Create Procedure stp_S_PayCycleDetails
	@PayCycleID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/31/2002
	Created By		: Yogesh P
	Description		: This Procedure returns the details of a specific PayCycle.

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @PayCycleID int
Declare @NYFlag tinyint
Declare @CNFServerInfoID int

Set @PayCycleID =  1
Set @NYFlag = 0
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1500)
Declare @TableName varchar(50)
Declare @PayCalendarTableName varchar(50)
BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	If @NYFlag = 0
		BEGIN
			Set @TableName = 'PayCycle'
			Set @PayCalendarTableName = 'PayCalendar'
		END
	Else If @NYFlag = 1
		BEGIN
			Set @TableName = 'NextYearPayCycle'
			Set @PayCalendarTableName = 'NextYearPayCalendar'
		END
	Else
		BEGIN
			Set @TableName = 'PayCycle'
			Set @PayCalendarTableName = 'PayCalendar'
		END

	Set @cmd = 'Select pc.PayCycleID,pc.EmployersID,pc.PayCycleName,pc.NbofPayChecks,
			pc.EmployerKey,pc.DataChangeDate,pc.AuditLogonID,
			(Select Distinct PayYearDate from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@PayCalendarTableName)+' 
					Where PayCycleID = '+ltrim(@PayCycleID)+') as PayrollStartDate,
			(Select Count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearPayCycle
				Where PayCycleID = '+ltrim(@PayCycleID)+' ) as NYFlag,
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo 
			where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 
			where CNFLogonID = pc.AuditlogonID)) as LastLogonName
			from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' pc Where
			pc.PayCycleID = '+ltrim(@PayCycleID)
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

