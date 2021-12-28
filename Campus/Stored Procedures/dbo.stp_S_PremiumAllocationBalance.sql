IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_S_PremiumAllocationBalance]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_S_PremiumAllocationBalance]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_S_PremiumAllocationBalance
	@personsID int,
	@fromDate smallDateTime,
	@toDate smallDateTime
AS


/**********************************************************************************************************************************************
--ProcedureName	: stp_S_PremiumAllocationBalance
	-- Purpose	: Selects the data for the Admin Premium Allocations and Balance Accounts History page
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 1/10/2005

	-- Modifications:

Date			Name			Description

**********************************************************************************************************************************************/

--Begin Test Code
--Declare @personsID int,@fromDate smallDateTime,@toDate smallDateTime
--Select @personsID = 285407, @fromDate = '2/1/2005', @toDate = '2/18/2005'
--End Test Code

--Begin Variable Declaration
DECLARE @tblAllocationBalance table(
	ProcessingDate smalldatetime,
	ProductName varchar(50),
	AllocationAmount decimal(18,2),
	PaidThroughDate smalldatetime,
	Balance decimal(18,2))
--End Variable Declaration
BEGIN
	SET NOCOUNT ON
	
	INSERT INTO @tblAllocationBalance
	SELECT 	convert(varchar,b.HistoryDataChangeDate,101),
		IsNull(p.ProductName,'ALL'),
		NULL,NULL,b.Balance
	FROM	PremiumPersonProductBalanceHistory b 
		LEFT OUTER JOIN Products p on b.ProductsID = p.ProductsID
	WHERE 	convert(varchar,b.DataChangeDate,101) BETWEEN @fromDate AND @toDate
		AND PersonsID = @PersonsID

	INSERT INTO @tblAllocationBalance
	SELECT 	convert(varchar,a.DataChangeDate,101),p.ProductName,
		a.AllocationAmount,a.PaidThroughDate,NULL
	FROM	PremiumAllocation a 
		INNER JOIN Products p on a.ProductsID = p.ProductsID
	WHERE 	convert(varchar,a.DataChangeDate,101) BETWEEN @fromDate AND @toDate
		AND PersonsID = @PersonsID

	SELECT 	ProcessingDate,ProductName,AllocationAmount,PaidThroughDate,Balance
	FROM 	@tblAllocationBalance
	ORDER BY ProcessingDate DESC
END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
