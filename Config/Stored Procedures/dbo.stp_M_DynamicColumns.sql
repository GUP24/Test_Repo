SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_M_DynamicColumns    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_DynamicColumns]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_DynamicColumns]
GO


/****** Object:  Stored Procedure dbo.stp_M_DynamicColumns    Script Date: 05/01/2002 3:10:10 PM ******/

Create Procedure stp_M_DynamicColumns
	@eeDynamicColumnsID int,
	@EmployersID int,
	@Caption varchar(50) = Null,
	@ColumnOrder tinyint = Null,
	@ForPersonViewable tinyint = 1,
	@ForPersonHidden tinyint = 0,
	@ForPersonUpdatable tinyint = 1,
	@ForManagerViewable tinyint = 1,
	@ForManagerHidden tinyint = 0,
	@ForManagerUpdatable tinyint = 1,
	@ForManagerInsertable tinyint = Null,
	@ValidatedByASP tinyint = 0,
	@AuditLogonID int,
	@EmployerKey varchar(30) = Null,
	@CNFServerInfoID int,
	@ReturnCode int Output
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/7/2002
	Created By		: Yogesh P
	Description		: This Procedure decides to Insert/Upate/Delete a DynamicColumn entry based on the Info provided

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @RowCount int


BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @CampDBName !=  ""
		BEGIN
			Set @cmd = 'Select @RowCount = count(*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns 
					where EmployersID = '+ltrim(@EmployersID)+' and eeDynamicColumnsID = '+ltrim(@eeDynamicColumnsID)
			Set @paramdef = N' @RowCount int Output '
			Set @cmd1 = N''+ltrim(@cmd)+''
			Exec sp_executesql  @cmd1, @paramdef, @RowCount Output 
		
			If @RowCount = 0
				BEGIN
					If Not (@Caption is Null)
						Exec stp_I_DynamicColumns  @eeDynamicColumnsID, @EmployersID, @Caption , @ColumnOrder , @ForPersonViewable ,
										 @ForPersonHidden ,	 @ForPersonUpdatable , @ForManagerViewable , @ForManagerHidden ,
										 @ForManagerUpdatable , @ForManagerInsertable , @ValidatedByASP , @AuditLogonID ,
										 @EmployerKey,@CNFServerInfoID, @ReturnCode Output
					Else
						Set @ReturnCode = -1
				END
		
			else if @RowCount = 1 
				BEGIN
					If Not (@Caption is Null)
						Exec stp_U_DynamicColumns  @eeDynamicColumnsID, @EmployersID, @Caption , @ColumnOrder , @ForPersonViewable ,
								 @ForPersonHidden , @ForPersonUpdatable , @ForManagerViewable , @ForManagerHidden , @ForManagerUpdatable ,
								 @ForManagerInsertable , @ValidatedByASP , @AuditLogonID , @EmployerKey,@CNFServerInfoID, @ReturnCode Output

					Else
						Exec stp_D_DynamicColumns @eeDynamicColumnsID,@EmployersID,@AuditLogonID,@CNFServerInfoID,@ReturnCode Output

				END

		END
	Else
		Set @ReturnCode = -1
END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

