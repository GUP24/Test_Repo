SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_ActiveClientAdmins    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_ActiveClientAdmins]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_ActiveClientAdmins]
GO


/****** Object:  Stored Procedure dbo.stp_S_ActiveClientAdmins    Script Date: 05/01/2002 3:08:16 PM ******/

Create Procedure stp_S_ActiveClientAdmins
	@EmployersID int,
	@CNFServerInfoID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/5/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of Active Administrators for the Employer

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1200)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	set @cmd = 'Select CampAdmin.AdministrationID,CampAdmin.FirstName,CampAdmin.LastName
		from '+ltrim(@CampDBName)+'.dbo.Administration CampAdmin 
		where  CampAdmin.EmployersID = '+ltrim(@EmployersID)+' 
			and CampAdmin.TerminationDate is null order by CampAdmin.FirstName,CampAdmin.LastName '


	Exec (@cmd)

END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

