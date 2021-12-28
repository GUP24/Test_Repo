SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_PayCycleList    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_PayCycleList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_PayCycleList]
GO
/****** Object:  Stored Procedure dbo.stp_S_PayCycleList    Script Date: 05/01/2002 3:08:19 PM ******/
Create Procedure stp_S_PayCycleList
	@EmployersID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/31/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of PayCycles

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @EmployersID int
Declare @NYFLag tinyint
Declare @CNFServerInfoID int

Set @EmployersID = 1
Set @NYFlag  = 0
Set @CNFServerInfoID =1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @TableName varchar(50)
Declare @PayCalendarTableName varchar(50)
BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0
		BEGIN
			Set @TableName = 'PayCycle'
			Set @PayCalendarTableName= 'PayCalendar'
		END
	Else If @NYFlag = 1
		BEGIN
			Set @TableName = 'NextYearPayCycle'
			Set @PayCalendarTableName= 'NextYearPayCalendar'
		END
	Else
		BEGIN
			Set @TableName = 'PayCycle'
			Set @PayCalendarTableName= 'NextYearPayCalendar'
		END


	Set @cmd = 'Select pc.PayCycleID,pc.PayCycleName,pc.NbofPayChecks,
			(Select Distinct PayYearDate from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@PayCalendarTableName)+' Where
				PayCycleID = pc.PayCycleID) as PayYearDate,
			(Select Count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearPayCycle
				Where PayCycleID = pc.PayCycleID ) as NYFlag
			from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' pc
			Where EmployersID = '+ltrim(@EmployersID)+' Order By pc.PayCycleName '
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

