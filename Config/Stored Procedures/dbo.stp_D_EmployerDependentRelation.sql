SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_D_EmployerDependentRelation    Script Date: 6/5/2002 2:49:19 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_D_EmployerDependentRelation]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_EmployerDependentRelation]
GO
/****** Object:  Stored Procedure dbo.stp_D_EmployerDependentRelation    Script Date: 05/01/2002 3:05:48 PM ******/
CREATE Procedure stp_D_EmployerDependentRelation
	@eeDependentRelationID int,
	@EmployersID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/5/2002
	Created By			: Yogesh P
	Description			: This Procedure deletes the Dependent Relation for a specific employer

	Modification Date	: 7/2/2002
	Modified By			: Yogesh P
	Description			: This procedure validates whether there is actual data present before processing
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(500)
Declare @cmd1 nvarchar(500), @paramdef nvarchar(100)
Declare @DeleteCount int
BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd1 = N''+' Select @DeleteCount  = Count(*) from '+ltrim(@CampDBName)+'.dbo.EmployerDependentRelation Where
									EmployersID = '+ltrim(@EmployersID)+' and eeDependentRelationID = '+ltrim(@eeDependentRelationID)
	Set @paramdef = N' @DeleteCount int Output '
	Exec sp_executesql @cmd1,@paramdef,@DeleteCount Output
	
	If @DeleteCount > 0
		BEGIN
			Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.EmployerDependentRelation
				Where EmployersID = '+ltrim(@EmployersID)+' and eeDependentRelationID = '+ltrim(@eeDependentRelationID)
			Exec (@cmd)
			If @@Error != 0  OR @@RowCount <= 0
				Set @ReturnCode = 1
			Else
				Set @ReturnCode = 0
		END
	Else
		Set @ReturnCode = -1

END






GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

