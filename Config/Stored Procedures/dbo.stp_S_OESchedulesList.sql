SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_OESchedulesList    Script Date: 6/5/2002 2:49:24 PM 
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OESchedulesList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OESchedulesList]
GO




Create Procedure stp_S_OESchedulesList
	@EmployersID int,
	@CNFServerInfoID int
as

	*********COMMENT INFORMATION*******
	Creation Date 		: 4/6/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of OESchedules defined for the Employer

	Modification Date	:
	Modified By		:
	Description		:

Declare @CampDBName varchar(50)
Declare @cmd varchar(500)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = 'Select os.eeClassID,c.ClassName,os.BeginDate,os.EndDate,os.EndCorrectDate
				from '+ltrim(@CampDBName)+'.dbo.OESchedules os 
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.Classes c
				ON os.eeClassID = c.eeClassID and os.EmployersID = c.EmployersID
				Where os.EmployersID = '+ltrim(@EmployersID)

	Exec (@cmd)

END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

 ******/
