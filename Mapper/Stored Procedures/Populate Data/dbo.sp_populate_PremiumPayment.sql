SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_populate_PremiumPayment    Script Date: 4/5/2002 10:25:45 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_populate_PremiumPayment]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_populate_PremiumPayment]
GO

CREATE PROCEDURE [dbo].[sp_populate_PremiumPayment]
	@iEmpID	int,
	@iJobId	int,
	@iDemo	int = 0

/******************************************************************
Purpose :   This stored procedure will populate data from the DataInBAFFPremiumPayment table
			to the PersonCoverage table

Inputs  :	@iEmpID		Employers ID
			@iJobID		Job ID

Returns :   None

Authors :	Thuy Bui			Created		01/24/2005
	
			Richard W Collins	Modified	08/23/2005	
			Removed TRUNC. and Replaced with DELETE FROM
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @iErrNo	int
DECLARE @iAudiltID	int

DECLARE	@vcMsg	varchar(255)


/*
DECLARE	@iEmpID	int,
		@iJobId	int,
		@iDemo	int

SELECT	@iEmpID	= xxx,
		@iJobId	= xxx,
		@iDemo	= 0
*/


SET @iAudiltID = -99

SET @iDemo = ISNULL(@iDemo, 0)

-- Clean out old data
DELETE FROM PremiumPayment65

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1
		
		GOTO ERRORHANDLER
	END


-- Add new data

INSERT 	INTO PremiumPayment65
		(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		PremiumPaymentID,
		CampusPremiumPaymentID,
		PersonsID,
		CampusPersonsID,
		EmployersLocationID,
		ProductsID,
		PaymentAmount,
		eePaymentTypeID,
		PaymentDate,
		DataChangeDate,
		AuditLogonID,
		ChangeFlag 
		)

SELECT	pp.[mapEmployersID] 						AS mapEmployersID,
		pp.[mapJobsID] 								AS mapJobsID,
		pp.[mapFileLoadLogID] 						AS mapFileLoadLogID,		
		pp.[RecordID] 								AS PremiumPaymentID,
		Null 										AS CampusPremiumPaymentID,
		pp.[RecordID] 								AS PersonsID,
		Null 										AS CampusPersonsID,
		CAST(pp.[EmployersLocationName] AS int)		AS EmployersLocationID,
		CAST(pp.[ProductsID] AS int) 				AS ProductsID,
		CAST(pp.[PaymentAmount] AS decimal(9, 2))	AS PaymentAmount,
		CAST(pp.[eePaymentTypeID] AS int)			AS eePaymentTypeID,
		CAST(pp.[PaymentDate] AS smalldatetime)		AS PaymentDate,
		GETDATE() 									AS DataChangeDate,
		@iAudiltID 									AS AuditLogonID,
		Null 										AS ChangeFlag
FROM	DataInBAFFPremiumPayment AS pp	
WHERE	pp.[mapJobsID] 	= 	@iJobID
AND		pp.[ErrorFlag] 	IS 	NULL


IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END
	

RETURN


ERRORHANDLER:
	SELECT @vcMsg =
		CASE @iErrNo
			WHEN 1 THEN 'Cannot TRUNCATE PremiumPayment65 table.'
			
			WHEN 2 THEN 'Cannot INSERT records into PremiumPayment65 table.'
			
			ELSE 'Encountered unknown error.'
		END
		
	RAISERROR(@vcMsg, 16, 1)
	
	RETURN

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

