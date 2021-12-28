SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_I_OEDefaults    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_OEDefaults]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_OEDefaults]
GO


/****** Object:  Stored Procedure dbo.stp_I_OEDefaults    Script Date: 05/01/2002 3:06:56 PM ******/

Create Procedure stp_I_OEDefaults
	@ProductsID int,
	@EmployersID int,
	@OEDefaultOptionID int = NULL,
	@OEDefaultCoverageAmount float = NULL,
	@OEDefaultCoverageID int = NULL,
	@OEDefaultLastYearOptionFlag tinyint = 1,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@CYtoNYEOIRuleFlag tinyint = 0,
	@ReturnCode int Output
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/6/2002
	Created By		: Yogesh P
	Description		: This Procedure inserts data in the OEDefaults table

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

	If @OEDefaultLastYearOptionFlag = 1
		BEGIN
			Set @OEDefaultOptionID = NULL
			Set @OEDefaultCoverageID = NULL	
		END

	If @CampDBName ! = ""
		BEGIN
			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.OEDefaults
					(ProductsID,EmployersID,OEDefaultOptionID,OEDefaultCoverageID,
					OEDefaultCoverageAmount,OEDefaultLastYearOptionFlag,CYtoNYEOIRuleFlag,
					EmployerKey,AuditLogonID)
					Values ('+ltrim(@ProductsID)+','+ltrim(@EmployersID)+','+isnull(ltrim(str(@OEDefaultOptionID)),@Str1)+',
						'+isnull(ltrim(str(@OEDefaultCoverageID)),@Str1)+','+isnull(ltrim(str(@OEDefaultCoverageAmount)),@Str1)+',
						'+isnull(ltrim(str(@OEDefaultLastYearOptionFlag)),1)+','+isnull(ltrim(str(@CYtoNYEOIRuleFlag)),0)+',
						'+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'
	

			Exec (@cmd)

			If @@Error != 0  OR @@RowCount <= 0 
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction
				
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
		Set @ReturnCode = 0
		GOTO ReturnResult
	ReturnResult:
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

