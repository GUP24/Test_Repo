SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_D_EmployersUILabel]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_EmployersUILabel]
GO

CREATE Procedure stp_D_EmployersUILabel
	@EmployersID int,
	@UILabelID int,
	@CNFServerInfoID int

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

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	set @cmd = 'delete from ' + @CampDBName + '.dbo.EmployersUILabel where EmployersID =  '+ltrim(@EmployersID) + ' and eeUILabelID = ' + ltrim(@UILabelID)

	--print @cmd
	exec sp_executesql @cmd
END
GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
Grant Execute on stp_D_EmployersUILabel to configuser
GO
 

