SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_AgeEmpProductCarrierDetails    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_AgeEmpProductCarrierDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_AgeEmpProductCarrierDetails]
GO
/****** Object:  Stored Procedure dbo.stp_S_AgeEmpProductCarrierDetails    Script Date: 05/01/2002 3:08:16 PM ******/
CREATE Procedure dbo.stp_S_AgeEmpProductCarrierDetails
				@ProductsID int,
				@EmployersID int,
				@NYFlag tinyint = 0,
				@CNFServerInfoID int

as
/**
	*********COMMENT INFORMATION*******
	Creation Date	: 3/24/2002
	Created By		: Yogesh P
	Description		: This Procedure returns the details of a specific AgeProductCarrier

	Modification Date	: 12/17/2002
	Modified By		: Yogesh
	Description		: This procedure returns the BaseDateforcostagecalculatilonid and the Name of the Base Date for the Product.
	
	Modification Date	: 3/1/2004
	Modified By		: Yogesh
	Description		: added 5.5 related changes
	
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(3000)
Declare @TableName varchar(50)
Declare @ProductsTableName varchar(50)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 1
		BEGIN
			Set @TableName = 'NextYearAgeEmpProductCarrier'
			Set @ProductsTableName = 'NextYearProducts'
		END
	Else
		BEGIN
			Set @TableName = 'AgeEmpProductCarrier'
			Set @ProductsTableName = 'Products'
		END

	Set @cmd = 'Select aepc.AgeEmpProdID, aepc.EmployersID, aepc.ProductsID, p.ProductName,p.BaseDateForCostAgeCalculationID as BaseDateforProductAvailibilityID, 
				(Select AgeFieldName from '+ltrim(@CampDBName)+'.dbo.eeAgeField where AgeFieldID = p.BaseDateForCostAgeCalculationID) as BaseDateName,
				aepc.CarriersID,c.Name as CarrierName, aepc.LaterofFlag, aepc.BeforeFlag,
				aepc.AgeField1ID,(Select AgeFieldName from '+ltrim(@CampDBName)+'.dbo.eeAgeField where AgeFieldID = aepc.AgeField1ID) as AgeField1Name,
				aepc.AgeField2ID,(Select AgeFieldName from  '+ltrim(@CampDBName)+'.dbo.eeAgeField where AgeFieldID = aepc.AgeField2ID) as AgeField2Name,
				aepc.AgeField3ID,(Select AgeFieldName from  '+ltrim(@CampDBName)+'.dbo.eeAgeField where AgeFieldID = aepc.AgeField3ID) as AgeField3Name,
				aepc.EmployerKey,aepc.DataChangeDate,aepc.AuditLogonID,AgeCalculationFlag,
				(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo 
					where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 
					where CNFLogonID = aepc.AuditlogonID)) as LastLogonName,
				(Select count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearAgeEmpProductCarrier Where
					ProductsID =aepc.ProductsID and CarriersID = aepc.CarriersID) as NYFlag
			from  '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' aepc 
				INNER JOIN  '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+'  p ON aepc.ProductsID = p.ProductsID and aepc.EmployersID = p.EmployersID
				INNER JOIN  '+ltrim(@CampDBName)+'.dbo.Carriers c  ON aepc.CarriersID = c.CarriersID
			Where aepc.ProductsID = '+ltrim(@ProductsID)+' and aepc.EmployersID = '+ltrim(@EmployersID)+' Order By aepc.ProductsID,aepc.CarriersID,aepc.DataChangeDate '
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
