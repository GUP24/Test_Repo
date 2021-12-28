Create Function stage.mapProperCase (@str VarChar(max))

/******************************************************************
Purpose :   This Proc will return a character string in mixed case.
			

Inputs  :   @str
		
Returns :   @str

Authors	:	Sean Macklin		21-Feb-2018

History:	

Notes:		
*******************************************************************/

Returns VarChar(max)

Begin

	Set @Str = @Str + '|'  --Len does not include trailing spaces, so we'll stick a character at the end so that it gets the correct value.

	Declare @Pos Int = 2
	Declare @Len Int = Len (@Str)
	Declare @uCode Int

	Set @Str = Upper (Left (@Str,1)) + Lower (Right (@Str,Len(@Str)-1))

	While @Pos <= @Len
	Begin
		Set @uCode = Unicode (SubString(@Str,@Pos-1,1))
		If Not ((@uCode >= 65 And @uCode <= 90)
			or (@uCode >= 97 And @uCode <= 122))
		Begin
			Set @Str = Left (@Str,@Pos-1) + Upper (SubString(@Str,@Pos,1)) + Right (@Str,@Len - @Pos)
		End
		Set @Pos = @Pos + 1
	End

	Return Left (@Str,@Len-1)
End
Go

exec dba.UDFStageToDbo
Go