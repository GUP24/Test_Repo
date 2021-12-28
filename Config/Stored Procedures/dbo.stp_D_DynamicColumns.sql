SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_D_DynamicColumns    Script Date: 6/5/2002 2:49:19 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_D_DynamicColumns]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_DynamicColumns]
GO


/****** Object:  Stored Procedure dbo.stp_D_DynamicColumns    Script Date: 05/01/2002 3:05:47 PM ******/

Create Procedure stp_D_DynamicColumns
	@eeDynamicColumnsID int,
	@EmployersID int,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/7/2002
	Created By		: Yogesh P
	Description		: This Procedure deletes a particular DynamicColumn

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(500)
Declare @Caption varchar(50)
Declare @RetVal int
Declare @CNFDynamicColumnsLabel varchar(50)


BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @CampDBName != ""
		BEGIN
			set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.DynamicColumns 
					where EmployersID = '+ltrim(@EmployersID)+' and eeDynamicColumnsID = '+ltrim(@eeDynamicColumnsID)

			Exec (@cmd)

			If @@Error != 0 or @@RowCount <= 0
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction

			if(exists (Select count(*) from CNF_DynamicColumns Where CNFeeDynamicColumnsID = @eeDynamicColumnsID and 
					CNFCurrentYearFlag  = 0))
				BEGIN
					Select @CNFDynamicColumnsLabel from CNF_DynamicColumns 
						Where CNFeeDynamicColumnsID = @eeDynamicColumnsID and CNFCurrentYearFlag = 0				

					If Not (@CNFDynamicColumnsLabel is NULL) 
						Exec stp_U_EmployerDynamicColumns @EmployersID,@CNFDynamicColumnsLabel,@Caption,@AuditLogonID,@RetVal Output
					Else
						Set @RetVal = 1
				END
			Else
				Set @RetVal = -1

			Goto CommitandComplete

		END
	Else
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END
		
	RollBackTransaction:
		Set @ReturnCode = 1
		Goto ReturnResult

	CommitandComplete:
		if (@RetVal IN (0,-1))
			Set @ReturnCode = 0
		else if @RetVal = 1
			Set @ReturnCode = 3
		GOTO ReturnResult

	ReturnResult:
END	



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

