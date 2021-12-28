SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_OESchedulesDetails    Script Date: 6/5/2002 2:49:24 PM 
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OESchedulesDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OESchedulesDetails]
GO




Create Procedure stp_S_OESchedulesDetails
	@eeClassID int,
	@EmployersID int,
	@CNFServerInfoID int
as


	*********COMMENT INFORMATION*******
	Creation Date 		: 4/6/2002
	Created By		: Yogesh P
	Description		: This Procedure returns the details of a specific OESchedule

	Modification Date	:
	Modified By		:
	Description		:

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = 'Select os.eeClassID,c.ClassName,os.EmployersID,os.BeginDate,os.EndDate,
				os.EndCorrectDate,os.Note1,os.Note2,os.Note3,os.Note4,os.Note5,
				os.Note6,os.Note7,os.AuditLogonID,os.DataChangeDate,os.EmployerKey,
				(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo 
				where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 
				where CNFLogonID = os.AuditlogonID)) as LastLogonName 
			from '+ltrim(@CampDBName)+'.dbo.OESchedules os INNER JOIN
				'+ltrim(@CampDBName)+'.dbo.Classes c
			ON os.eeClassID = c.eeClassID and os.EmployersID = c.EmployersID
			Where os.eeClassID = '+ltrim(@eeClassID)+' and os.EmployersID = '+ltrim(@EmployersID)


	Exec (@cmd)

END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

******/
