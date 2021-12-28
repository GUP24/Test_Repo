SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_EmployersUILabel]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_EmployersUILabel]
GO

CREATE Procedure stp_M_EmployersUILabel
	@EmployersID int,
	@UILabelID int,
	@LabelText varchar(255),
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int output,
	@NewID int output

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 10/19/2004
	Created By		: scudd
	Description		: This Procedure modifies a customized UI label for a particular Employer

	Modification Date	: 
	Modified By		: 
	Description		: 

**/


/** Test Variable Definition
Declare @CNFServerInfoID int
Declare @EmployersID int

Set @CNFServerInfoID = 1
Set  @EmployersID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd nvarchar(4000)
Declare @paramdef nvarchar(100)
Declare @Exists int

select @ReturnCode = 0, @NewID = 0

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = N''+' Select @Exists = count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersUILabel where EmployersID =  '+ltrim(@EmployersID) + ' and eeUILabelID = ' + ltrim(@UILabelID) + ''
	Set @paramdef = N'@Exists int Output'
	Exec sp_executesql @cmd, @paramdef, @Exists output

	if @Exists <> 0
		if @LabelText = "" or @LabelText is null
			set @cmd = 'delete from ' + @CampDBName + '.dbo.EmployersUILabel where EmployersID =  '+ltrim(@EmployersID) + ' and eeUILabelID = ' + ltrim(@UILabelID)
		else
			set @cmd = 'update ' + @CampDBName + '.dbo.EmployersUILabel set LabelText = ''' + @LabelText + ''' where EmployersID =  '+ltrim(@EmployersID) + ' and eeUILabelID = ' + ltrim(@UILabelID)
	else
		set @cmd = 'insert into ' + @CampDBName + '.dbo.EmployersUILabel values (' + ltrim(@UILabelID) + ', ' + ltrim(@EmployersID) + ', ''' + @LabelText + ''', GetDate(), ' + ltrim(@AuditLogonID) + ')'

	--print @cmd
	exec sp_executesql @cmd
END
GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
Grant Execute on stp_M_EmployersUILabel to configuser
GO
 

