SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_EmployersUILabel]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_EmployersUILabel]
GO

CREATE Procedure stp_S_EmployersUILabel
	@EmployersID int,
	@CNFServerInfoID int

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 10/19/2004
	Created By		: scudd
	Description		: This Procedure returns a list of Customized UI Labels for a particular Employer

	Modification Date	: 4/29/2008
	Modified By		: Subhash
	Description		: New filed: LabelTypeID Added for Release 8.6

**/


/** Test Variable Definition
Declare @CNFServerInfoID int
Declare @EmployersID int

Set @CNFServerInfoID = 1
Set  @EmployersID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd nvarchar(4000)
BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = 'select ' + ltrim(@EmployersID) + ' EmployersID, e.eeUILabelID, e.LabelDefaultText, e.LabelTypeID, eui.LabelText, eui.DataChangeDate, (select CNFFirstName + '' '' + CNFLastName from CNF_UserInfo where CNFUserInfoID = eui.AuditLogonID) LastLogonName, ' + ltrim(@CNFServerInfoID) + ' CNFServerInfoID
		       from ' + @CampDBName + '.dbo.eeUILabel e left join ' + @CampDBName + '.dbo.EmployersUILabel eui on e.eeUILabelID = eui.eeUILabelID and eui.employersid = ' + ltrim(@EmployersID) + '
		       where eui.EmployersID is null or eui.EmployersID =  '+ltrim(@EmployersID) + '
		       order by e.eeUILabelID'

	--print @cmd
	exec sp_executesql @cmd
END
GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
Grant Execute on stp_S_EmployersUILabel to configuser
GO
 

