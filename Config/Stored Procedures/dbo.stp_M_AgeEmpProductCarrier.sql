SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_M_AgeEmpProductCarrier    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_AgeEmpProductCarrier]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_AgeEmpProductCarrier]
GO
/****** Object:  Stored Procedure dbo.stp_M_AgeEmpProductCarrier    Script Date: 05/01/2002 3:10:10 PM ******/
Create Procedure stp_M_AgeEmpProductCarrier
		@AgeEmpProdID int = Null,
		@ProductsID int ,
		@EmployersID int,
		@CarriersID int,
		@AgeField1ID int = 0,
		@AgeField2ID int = 0,
		@AgeField3ID int = 0,
		@LaterofFlag tinyint = 0,
		@BeforeFlag tinyint = 0,
		@EmployerKey varchar(30) = Null,
		@AuditLogonID int,
		@CNFServerInfoID int,
		@NYFlag tinyint = 0,
		@ReturnCode int Output,
		@NewID int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 3/24/2002
	Created By		: Yogesh P
	Description		: This Procedure processes information for the AgeEmpProductCarrier table

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(500)
BEGIN
	If Not (@AgeEmpProdID is Null)
		BEGIN
			Exec stp_U_AgeEmpProductCarrier 	@AgeEmpProdID,@ProductsID,@EmployersID,@CarriersID,
									@AgeField1ID,@AgeField2ID,@AgeField3ID,@LaterofFLag,@BeforeFlag, 
									@EmployerKey,@AuditLogonID,@CNFServerInfoID,@NYFlag,@ReturnCode Output
			Set @NewID  = -2
		END
	Else
		BEGIN 
			Exec stp_I_AgeEmpProductCarrier 	@AgeEmpProdID,@ProductsID,@EmployersID,@CarriersID,
									@AgeField1ID,@AgeField2ID,@AgeField3ID,@LaterofFLag,@BeforeFlag, 
									@EmployerKey,@AuditLogonID,@CNFServerInfoID,@NYFlag,@ReturnCode Output,
									@NewID Output

		END
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

