SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_I_NextYearSalLabels    Script Date: 6/5/2002 2:49:20 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_NextYearSalLabels]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_NextYearSalLabels]
GO


/****** Object:  Stored Procedure dbo.stp_I_NextYearSalLabels    Script Date: 05/01/2002 3:06:56 PM ******/

CREATE Procedure stp_I_NextYearSalLabels
	@EmployersID int,
	@LabelName varchar(50) ,
	@LabelValue varchar(50) = Null,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/7/2002
	Created By		: Yogesh P
	Description		: This Procedure inserts a record in the NextYearSalLabels

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN

			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.NextYearSalLabels
					(EmployersID,'+ltrim(@LabelName)+',EmployerKey,AuditLogonID)
					Values	('+ltrim(@EmployersID)+','+isnull('"'+ltrim(@LabelValue)+'"',@Str1)+',
						'+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'

			Exec (@cmd)
	
			If @@Error != 0  OR @@RowCount <= 0 
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction
			
			GOTO CommitandComplete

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
		Set @ReturnCode = 0
		GOTO ReturnResult

	ReturnResult:
END	





GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

